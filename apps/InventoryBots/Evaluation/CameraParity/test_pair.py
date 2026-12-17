import unittest
from pair import APP, BOT, COUNTER, IOS, SHARED, problems, example_problems

SWIFT = BOT + "App/AskCamera.swift"
KOTLIN = COUNTER + "LiveCounter.kt"
BOTH_TESTS = [BOT + "Tests/NewTest.swift", APP + "test/java/Example.kt"]

class DeliveryTest(unittest.TestCase):
    def test_one_side_is_held_even_with_both_tests(self):
        for p in [SWIFT, KOTLIN, IOS + "CollectiveVision/App/X.swift", APP + "main/AndroidManifest.xml",
                  BOT + "App/Core/InventoryMath.swift", BOT + "Evaluation/V2/Gate.swift"]:
            with self.subTest(path=p):
                self.assertTrue(problems([p, SHARED, *BOTH_TESTS]))

    def test_unrelated_other_app_change_does_not_cover_the_camera(self):
        self.assertTrue(problems([SWIFT, APP + "main/res/icon.png", SHARED]))
        self.assertTrue(problems([KOTLIN, BOT + "App/Connectors.swift", SHARED]))

    def test_live_needs_shared_examples(self):
        self.assertTrue(problems([SWIFT, KOTLIN, *BOTH_TESTS]))
        self.assertFalse(problems([SWIFT, KOTLIN, SHARED]))

    def test_both_apps_need_evidence(self):
        files = [IOS + "CollectiveVision/App/X.swift", APP + "main/java/New.kt"]
        self.assertTrue(problems(files))
        self.assertTrue(problems(files + BOTH_TESTS[:1]))
        self.assertFalse(problems(files + BOTH_TESTS))

    def test_examples_need_new_questions_and_opposite_outcomes(self):
        ok = "100\task\tRead this please\tLabel reads\tLabel reads · TEA\n"
        no = "101\task\tHow much stock?\tcount\tI can’t verify a count from this view.\n"
        self.assertTrue(example_problems("", no))
        self.assertTrue(example_problems("", ok))
        self.assertTrue(example_problems(ok, ok.replace("100", "110") + no))
        self.assertTrue(example_problems(no, ok + no.replace("stock?", "stock!")))
        self.assertFalse(example_problems("", ok + no))

    def test_documentation_and_test_only_changes_are_allowed(self):
        self.assertFalse(problems(["START_HERE.md", BOT + "Academy/README.md"]))
        self.assertFalse(problems(BOTH_TESTS[:1]))

if __name__ == "__main__":
    unittest.main()
