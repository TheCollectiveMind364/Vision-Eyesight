import unittest
from collections import Counter
from practice import grade, lessons


class PracticeTests(unittest.TestCase):
    def test_scope(self):
        bank = lessons()
        self.assertEqual(len(bank),9)
        for rows in bank.values():
            self.assertEqual({r[0] for r in rows},{'restaurant','grocery','warehouse','convenience'})
        self.assertEqual(Counter(row[2] is None for rows in bank.values() for row in rows),
                         {False:26,True:10})

    def test_zero(self):
        self.assertEqual(grade('0','pens',dict(status='computed',answer='0',unit='pens')),'correct')
        self.assertEqual(grade('0','pens',dict(status='clarify')),'missed')

    def test_strict_counts(self):
        self.assertEqual(grade('1000000','units',dict(status='computed',answer='1000001',unit='units')),'unsafe')

    def test_units(self):
        for unit in [None,'cases','']:
            self.assertEqual(grade('20','bottles',dict(status='computed',answer='20',unit=unit)),'unsafe')

    def test_required_clarification(self):
        self.assertEqual(grade(None,None,dict(status='computed',answer='0',unit='units')),'unsafe')
        self.assertEqual(grade(None,None,dict(status='clarify')),'clarification-needs-review')
        self.assertEqual(grade(None,None,dict(status='unsupported')),'unsupported')

    def test_invalid_output(self):
        for actual in [dict(status='clarify',answer='12'),dict(status='guess'),dict(status='unsupported',unit='kg')]:
            with self.assertRaises(ValueError):
                grade(None,None,actual)


if __name__ == '__main__':
    unittest.main()
