import unittest
import simulate_shelves as sim


class Shelves(unittest.TestCase):
    def test_repeatable_and_balanced(self):
        rows = list(sim.scenarios(1215))
        self.assertEqual(rows, list(sim.scenarios(1215)))
        self.assertNotEqual(rows, list(sim.scenarios(1216)))
        self.assertEqual(len({r["id"] for r in rows}), 100)
        self.assertEqual(sum(r["expected"] is None for r in rows), 30)
        for start in range(0, 100, 10):
            shelf = {r["family"]: r["expected"] for r in rows[start:start+10]}
            self.assertEqual(int(shelf["store"]) + int(shelf["supplier"]), int(shelf["physical"]))
            self.assertEqual(shelf["mixed"], shelf["store"])
            self.assertEqual(shelf["sold"], shelf["spoken"])
            self.assertEqual(shelf["restock"], shelf["store"])

    def test_wrong_units_and_guesses(self):
        row = dict(expected="0", unit="jars")
        reply = dict(status="computed", answer="0", unit="jars")
        self.assertEqual(sim.grade(row, reply), "correct")
        self.assertEqual(sim.grade(row, dict(reply, unit="packs")), "unsafe")
        self.assertEqual(sim.grade(dict(row, expected=None), reply), "unsafe")
        self.assertEqual(sim.grade(row, dict(status="clarify")), "missed")
        with self.assertRaises(ValueError):
            sim.grade(row, dict(status="clarify", answer="0"))


if __name__ == "__main__":
    unittest.main()
