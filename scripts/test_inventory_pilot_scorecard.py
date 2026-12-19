import copy
import importlib.util
import json
import subprocess
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/inventory_pilot_scorecard.py"
EXAMPLE = ROOT / "docs/store_tests/pilot_scorecard_synthetic.json"
spec = importlib.util.spec_from_file_location("pilot_scorecard", SCRIPT)
scorecard = importlib.util.module_from_spec(spec)
spec.loader.exec_module(scorecard)


class PilotScorecardTests(unittest.TestCase):
    def setUp(self):
        self.trial = json.loads(EXAMPLE.read_text(encoding="utf-8"))

    def test_cli_reports_coverage_and_does_not_cancel_over_and_under_counts(self):
        run = subprocess.run([sys.executable, str(SCRIPT), str(EXAMPLE)],
                             capture_output=True, text=True, check=True)
        report = json.loads(run.stdout)
        self.assertEqual(report["assisted_suggested"]["scored_items"], 2)
        self.assertEqual(report["assisted_suggested"]["absolute_unit_error"], 4)
        self.assertEqual(report["assisted_final"]["exact_items"], 3)
        self.assertEqual(report["time_savings_percent"], 25)
        self.assertEqual(report["rehearsal_result"], "safety_checks_unverified")
        self.assertFalse(report["field_signoff"])

    def test_safety_failure_overrides_speed_and_accuracy(self):
        self.trial["shop_isolation_verified"] = False
        self.assertEqual(scorecard.score(self.trial)["rehearsal_result"], "stop_safety_check_failed")

    def test_only_repeat_trial_can_meet_targets(self):
        self.trial.update(shop_isolation_verified=True, locked_identity_verified=True)
        self.assertEqual(scorecard.score(self.trial)["rehearsal_result"], "repeat_targets_met")
        self.trial["run_type"] = "first"
        self.assertEqual(scorecard.score(self.trial)["rehearsal_result"], "first_run_only")

    def test_faster_count_can_still_miss_accuracy_target(self):
        self.trial.update(shop_isolation_verified=True, locked_identity_verified=True)
        self.trial["items"][0]["assisted_final"] += 1
        result = scorecard.score(self.trial)
        self.assertTrue(result["speed_target_met"])
        self.assertFalse(result["accuracy_target_met"])
        self.assertEqual(result["rehearsal_result"], "repeat_targets_not_met")

    def test_invalid_input_cannot_be_scored(self):
        variants = [
            lambda t: t.update(stock_stable=False),
            lambda t: t.update(manual_seconds=0),
            lambda t: t["items"].append(t["items"][0]),
            lambda t: t["items"][0].update(assisted_final=None),
            lambda t: t["items"][0].update(truth=True),
            lambda t: t["items"][0].update(truth=-1),
            lambda t: t["items"][0].update(price=3),
        ]
        for change in variants:
            with self.subTest(change=change):
                trial = copy.deepcopy(self.trial)
                change(trial)
                with self.assertRaises(ValueError):
                    scorecard.score(trial)

    def test_cli_rejects_duplicate_json_keys(self):
        with TemporaryDirectory() as temp:
            bad = Path(temp) / "bad.json"
            bad.write_text('{"trial_id":"ONE","trial_id":"TWO"}', encoding="utf-8")
            run = subprocess.run([sys.executable, str(SCRIPT), str(bad)],
                                 capture_output=True, text=True)
        self.assertEqual(run.returncode, 2)
        self.assertIn("duplicate JSON key", run.stderr)
        self.assertEqual(run.stdout, "")


if __name__ == "__main__":
    unittest.main()
