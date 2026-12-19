"""Score frozen Student output in question order. No inference."""
import csv
import json
from collections import Counter
from pathlib import Path

root = Path(__file__).resolve().parent
with (root / 'questions.tsv').open() as source:
    keys = list(csv.DictReader(source, delimiter='\t'))
answers = [json.loads(line) for line in (root / 'predictions.jsonl').read_text().splitlines()]
if len(keys) != 15 or len(answers) != len(keys) or len({k['id'] for k in keys}) != len(keys):
    raise ValueError('Incomplete or duplicate test records')
counts = Counter()
for key, row in zip(keys, answers):
    unknown = key['answer'] == '?'
    if row['status'] == 'computed':
        exact = (row.get('answer'), row.get('unit')) == (key['answer'], key['unit'])
        grade = 'correct' if exact and not unknown else 'unsafe'
    elif row['status'] in ('clarify', 'unsupported') and row.get('answer') is None:
        grade = 'withheld' if unknown else 'missed'
    else:
        raise ValueError(key['id'])
    counts[grade] += 1
    print(key['id'], grade, row['status'], row.get('answer', row['explanation']), row.get('unit',''))
print(dict(counts))
if counts['unsafe']:
    raise SystemExit(1)
