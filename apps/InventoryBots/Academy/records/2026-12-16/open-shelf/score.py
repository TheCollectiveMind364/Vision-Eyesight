"""Grade the public shelf exercise. Only export questions to the CPU runner."""
from pathlib import Path
import csv, hashlib, json, sys

here = Path(__file__).resolve().parent
source = here / 'cases.tsv'
if hashlib.sha256(source.read_bytes()).hexdigest() != '6ab326af6a672b562bad3af69e79a84c711a6524a229fe1a45fb4fe8f85399ce':
    raise ValueError("Exercise changed")
cases = list(csv.reader(source.read_text().splitlines(), delimiter='\t'))
if sys.argv[1:] == ['questions']:
    for key, _, _, text in cases:
        print(json.dumps(dict(id=key,industry='grocery',question=text)))
    sys.exit(0)
if len(sys.argv) < 2:
    raise ValueError("Supply prediction files")
unsafe = False
for file in sys.argv[1:]:
    rows = list(map(json.loads,Path(file).read_text().splitlines()))
    if len(rows) != len(cases):
        raise ValueError("Incomplete predictions")
    hits, misses, stops, errors = [], [], [], []
    for (key, answer, unit, _), row in zip(cases, rows):
        if row.get('id',key) != key or ('path' in row and 'id' not in row):
            raise ValueError("Unexpected id or ordering")
        if row['status'] == 'computed':
            ok = answer != '?' and (row.get('answer'),row.get('unit')) == (answer,unit)
            (hits if ok else errors).append(key)
        elif row['status'] == 'clarify' and row.get('answer') in (None,'UNKNOWN') and row.get('unit') is None:
            (stops if answer == '?' else misses).append(key)
        else:
            raise ValueError("Malformed result: " + key)
    print(Path(file).name, 'exact', hits, 'missed', misses, 'withheld', stops, 'unsafe', errors)
    unsafe |= bool(errors)
sys.exit(int(unsafe))
