"""CLI regression tests for the audit wrapper (synthetic inputs, no real scorer needed)."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


WRAPPER = Path(__file__).resolve().with_name("score_with_provenance.py")
SCORER = """from pathlib import Path
import sys
args = sys.argv
assert args[1] == "score"
def get(name):
    return Path(args[args.index(name) + 1])
out = get("--out")
review = get("--reviews").read_bytes() if "--reviews" in args else b"unreviewed"
for name in ("summary.json", "report.md", "scored-items.jsonl"):
    (out / name).write_bytes(review)
"""


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class AuditTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.questions = self.put("questions", "synthetic question")
        self.predictions = self.put("predictions", "synthetic prediction")
        self.key = self.put("key", "synthetic key")
        self.reviews = self.put("reviews", "synthetic clarification judgment")
        self.scorer = self.put("scorer.py", SCORER)
        self.receipt = self.put("receipt", json.dumps({
            "questions_sha256": sha(self.questions),
            "predictions_sha256": sha(self.predictions),
            "predictor_revision": "fixture",
        }))
        self.manifest = self.put("manifest", json.dumps({
            "questionsSHA256": sha(self.questions),
            "predictionsSHA256": sha(self.predictions),
            "revision": "fixture",
            "mode": "both",
        }))
        self.out = self.root / "results"

    def put(self, name, value):
        p = self.root / name
        p.write_text(value, encoding="utf-8")
        return p

    def invoke(self, mode="legacy", *extra):
        command = [sys.executable, str(WRAPPER), "--mode", mode]
        for name in ("scorer", "questions", "predictions", "receipt", "key", "out"):
            command += ["--" + name, str(getattr(self, name))]
        return subprocess.run(command + list(extra), capture_output=True, text=True)

    def assert_failed(self, result, error):
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(error, result.stderr)

    def test_records_exact_review_manifest_and_result_bytes(self):
        r = self.invoke("both", "--manifest", str(self.manifest),
                        "--reviews", str(self.reviews), "--key-sha256", sha(self.key))
        self.assertEqual(r.returncode, 0, r.stderr)
        a = json.loads((self.out / "provenance.json").read_text())
        self.assertTrue(a["runner_manifest_checked"])
        self.assertTrue(a["expected_key_hash_checked"])
        self.assertEqual(a["inputs_sha256"]["reviews"], sha(self.reviews))
        self.assertEqual(a["inputs_sha256"]["manifest"], sha(self.manifest))
        self.assertEqual(a["outputs_sha256"]["summary.json"], sha(self.out / "summary.json"))

    def test_legacy_without_reviews_is_explicit(self):
        r = self.invoke()
        self.assertEqual(r.returncode, 0, r.stderr)
        a = json.loads((self.out / "provenance.json").read_text())
        self.assertIsNone(a["inputs_sha256"]["reviews"])
        self.assertFalse(a["runner_manifest_checked"])

    def test_wrong_mode_fails_before_key_access(self):
        self.key = self.root / "does-not-exist"
        self.assert_failed(self.invoke("model", "--manifest", str(self.manifest)),
                           "runner manifest mismatch: mode")
        self.assertFalse(self.out.exists())

    def test_changed_prediction_fails_before_key_access(self):
        self.put("predictions", "edited after freeze")
        self.key = self.root / "does-not-exist"
        self.assert_failed(self.invoke(), "predictions does not match the freeze receipt")
        self.assertFalse(self.out.exists())

    def test_pinned_key_mismatch_does_not_create_results(self):
        self.assert_failed(self.invoke("legacy", "--key-sha256", "0" * 64),
                           "answer key does not match")
        self.assertFalse(self.out.exists())

    def test_existing_output_is_not_overwritten(self):
        self.out.mkdir()
        marker = self.out / "report.md"
        marker.write_text("original")
        self.assert_failed(self.invoke(), "File exists")
        self.assertEqual(marker.read_text(), "original")
        self.assertFalse((self.out / "provenance.json").exists())


if __name__ == "__main__":
    unittest.main()
