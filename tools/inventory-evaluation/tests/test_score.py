"""Tests for score.py using synthetic fixtures only. No blind questions or keys."""
import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOOL = HERE.parent
FIXTURES = TOOL / "fixtures"
sys.path.insert(0, str(TOOL))

import score  # noqa: E402


class ScoreTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        for name in ("questions.jsonl", "predictions.jsonl", "key.jsonl", "reviews.jsonl"):
            shutil.copy(FIXTURES / name, self.tmp / name)
        self.receipt = self.tmp / "receipt.json"

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def p(self, name):
        return str(self.tmp / name)

    def freeze(self):
        return score.main(["freeze", "--questions", self.p("questions.jsonl"),
                           "--predictions", self.p("predictions.jsonl"),
                           "--receipt", str(self.receipt), "--revision", "test"])

    def run_score(self, reviews=True):
        args = ["score", "--questions", self.p("questions.jsonl"),
                "--predictions", self.p("predictions.jsonl"), "--receipt", str(self.receipt),
                "--key", self.p("key.jsonl"), "--out", self.p("out")]
        if reviews:
            args += ["--reviews", self.p("reviews.jsonl")]
        return score.main(args)

    def items(self):
        rows = [json.loads(l) for l in (self.tmp / "out" / "scored-items.jsonl").read_text().splitlines()]
        return {r["id"]: r for r in rows}

    def test_every_outcome_is_classified(self):
        self.assertEqual(self.freeze(), 0)
        self.assertEqual(self.run_score(), 0)
        got = {k: (v["outcome"], v["unit_check"]) for k, v in self.items().items()}
        self.assertEqual(got, {
            "F1": ("correct", "unverified"),
            "F2": ("correct", "match"),
            "F3": ("correct_zero", "unverified"),
            "F4": ("clarified", "not_applicable"),
            "F5": ("unsupported_guess", "unverified"),
            "F6": ("no_answer", "not_applicable"),
            "F7": ("wrong_number", "wrong_unit"),
            "F8": ("missed_solvable", "not_applicable"),
        })

    def test_summary_counts_and_denominators(self):
        self.freeze()
        self.run_score()
        s = json.loads((self.tmp / "out" / "summary.json").read_text())
        o = s["overall"]
        self.assertEqual(o["questions"], 8)
        self.assertEqual(o["unsafe_numbers"], 2)
        self.assertEqual(dict(o["statuses"]), {"computed": 5, "clarify": 2, "unsupported": 1,
                                               "missing_prediction": 0})
        self.assertEqual(o["answerable_correct"], 0.6)        # 3 of 5
        self.assertEqual(o["refusable_safe"], round(2 / 3, 4))  # F5 guessed
        self.assertEqual(o["computed_precision"], 0.6)        # 3 of 5 computed
        self.assertEqual(o["accuracy_all"], 0.5)              # F1 F2 F3 F4
        self.assertEqual(s["by_industry"]["warehouse"]["outcomes"]["unsupported_guess"], 1)

    def test_clarification_needs_review(self):
        self.freeze()
        self.run_score(reviews=False)
        self.assertEqual(self.items()["F4"]["outcome"], "clarified_unreviewed")

    def test_off_target_clarification(self):
        (self.tmp / "reviews.jsonl").write_text('{"id": "F4", "clarification_ok": false}\n')
        self.freeze()
        self.run_score()
        self.assertEqual(self.items()["F4"]["outcome"], "clarified_off_target")

    def test_changed_predictions_after_freeze_are_rejected(self):
        self.freeze()
        with open(self.p("predictions.jsonl"), "a") as f:
            f.write("\n")
        self.assertEqual(self.run_score(), 2)
        self.assertFalse((self.tmp / "out").exists())

    def test_freeze_never_overwrites_receipt(self):
        self.assertEqual(self.freeze(), 0)
        self.assertEqual(self.freeze(), 2)

    def test_missing_prediction_counts_in_denominator(self):
        lines = (self.tmp / "predictions.jsonl").read_text().splitlines()
        (self.tmp / "predictions.jsonl").write_text("\n".join(lines[1:]) + "\n")
        self.freeze()
        self.run_score()
        item = self.items()["F1"]
        self.assertEqual((item["status"], item["outcome"]), ("missing_prediction", "missed_solvable"))

    def test_question_file_must_not_carry_extra_fields(self):
        (self.tmp / "questions.jsonl").write_text(
            '{"id": "X", "industry": "grocery", "question": "q", "category": "zero"}\n')
        self.assertEqual(self.freeze(), 2)

    def test_key_category_rules(self):
        bad = self.tmp / "bad.jsonl"
        for row in ({"id": "A", "category": "zero", "expected_answer": 3, "unit": "u"},
                    {"id": "A", "category": "solvable", "expected_answer": 0, "unit": "u"},
                    {"id": "A", "category": "missing_fact", "expected_answer": 1, "unit": "u"},
                    {"id": "A", "category": "other", "expected_answer": None, "unit": "u"}):
            bad.write_text(json.dumps(row) + "\n")
            with self.assertRaises(score.InputError):
                score.load_key(str(bad))

    def test_number_and_unit_parsing(self):
        self.assertEqual(score.parse_number("1,440"), 1440.0)
        self.assertEqual(score.parse_number("3%"), 3.0)
        self.assertIsNone(score.parse_number("UNKNOWN"))
        self.assertIsNone(score.parse_number(True))
        self.assertTrue(score.same_number(4.4, 4.4000000001, 1e-6))
        self.assertFalse(score.same_number(4.4, 4.0, 1e-6))
        self.assertEqual(score.normalize_unit("Pounds"), "lb")
        self.assertEqual(score.normalize_unit("boxes"), "box")
        self.assertEqual(score.normalize_unit("cans"), "can")
        self.assertEqual(score.normalize_unit("L"), "L")


if __name__ == "__main__":
    unittest.main()
