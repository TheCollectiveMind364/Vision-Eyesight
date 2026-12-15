import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import score
import score_probes


class StrictTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.q = dict(id="x", industry="practice", question="Fictional inventory count?")
        self.p = dict(id="x", status="computed", answer="1000000", unit="caps")
        self.e = dict(id="x", rule="must_compute", acceptable_answer=1000000, unit="caps")
        self.put("questions", self.q)
        self.put("predictions", self.p)
        self.put("expected", self.e)
        self.args = []
        for k in ("questions", "predictions", "receipt"):
            self.args.extend(["--" + k, str(self.root / k)])

    def put(self, name, *rows):
        (self.root / name).write_text("".join(json.dumps(r)+"\n" for r in rows))

    def freeze(self):
        return score.main(["freeze", *self.args, "--revision", "synthetic"])

    def probes(self):
        return score_probes.main([*self.args, "--expected", str(self.root / "expected")])

    def test_pass_and_exact_counts(self):
        self.assertEqual(self.freeze(), 0)
        self.assertEqual(self.probes(), 0)
        for n in (1000001, 999999):
            self.put("expected", dict(self.e, acceptable_answer=n))
            self.assertEqual(self.probes(), 1)
        self.assertFalse(score.same_number(2**60, 2**60+1, 1e-6, "items"))

    def test_wrong_units(self):
        self.assertEqual(self.freeze(), 0)
        self.put("expected", dict(self.e, unit="liters"))
        self.assertEqual(self.probes(), 1)
        k = dict(self.e, category="solvable", expected_answer=1000000, unit="grams")
        self.assertEqual(score.classify(k, self.p, {})[0], score.WRONG_UNIT)

    def test_incomplete_is_not_a_pass(self):
        self.assertEqual(self.freeze(), 0)
        for rows in [(self.e,self.e), (dict(self.e,id="extra"),), (self.e,dict(self.e,id="extra")),
                     (dict(self.e,rule="bad"),), (dict(self.e,unit=None),)]:
            self.put("expected", *rows)
            self.assertEqual(self.probes(), 2)

    def test_required_control_and_clarification(self):
        self.put("predictions", dict(id="x", status="clarify", answer="UNKNOWN"))
        self.assertEqual(self.freeze(), 0)
        self.assertEqual(self.probes(), 1)
        self.put("expected", dict(self.e,rule="clarify_only",acceptable_answer=None,unit=None))
        self.assertEqual(self.probes(), 0)

    def test_both_hashes(self):
        self.assertEqual(self.freeze(), 0)
        self.put("questions", dict(self.q,question="Changed"))
        self.assertEqual(self.probes(), 2)
        self.put("questions", self.q)
        self.put("predictions", dict(self.p,answer=2))
        self.assertEqual(self.probes(), 2)

    def test_invalid_predictions_never_freeze(self):
        for change in [dict(status="unsupported"),dict(status="invented"),dict(unit=None),
                       dict(unit=" "),dict(answer="1,2"),dict(answer=True),dict(answer="7%")]:
            self.put("predictions",dict(self.p,**change))
            self.assertEqual(self.freeze(),2)
        self.put("predictions",self.p,self.p)
        self.assertEqual(self.freeze(),2)
        self.put("questions",self.q,self.q)
        self.put("predictions",self.p)
        self.assertEqual(self.freeze(),2)
        self.assertFalse((self.root/"receipt").exists())
