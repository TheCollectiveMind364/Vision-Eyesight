"""Verify frozen inputs, CPU manifests, IDs, statuses, units and exact values."""
import csv
import hashlib
import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parent
cases = list(csv.reader((root/'cases.tsv').read_text().splitlines(),delimiter='\t'))
transfer = list(csv.DictReader((root/'transfer/questions.tsv').read_text().splitlines(),delimiter='\t'))
if len(cases)!=12 or len(transfer)!=12:
    raise ValueError('Missing questions')
data = [(r[0],r[3],r[1],r[2]) for r in cases]
extra = [(r['id'],r['question'],r['answer'],r['unit']) for r in transfer]
def questions(rows):
    return ''.join(json.dumps(dict(id=k,industry='grocery',question=q))+'\n' for k,q,_,_ in rows).encode()
if sys.argv[1:] == ['transfer']:
    sys.stdout.buffer.write(questions(extra))
    sys.exit(0)
def sha(b):
    return hashlib.sha256(b).hexdigest()
bad = False
for path,rows,rev in [('model-v1/both',data,'5a6702e'),('model-v2/questions',data,'a8008af'),
                      ('model-v2/transfer-input',extra,'a8008af'),
                      ('model-v3/questions',data,'98cbc5b'),('model-v3/transfer-input',extra,'98cbc5b')]:
    raw = (root/(path+'.jsonl')).read_bytes()
    m = json.loads((root/(path+'.jsonl.manifest.json')).read_text())
    if (sha(raw) != m['predictionsSHA256'] or sha(questions(rows)) != m['questionsSHA256']
            or not m['revision'].startswith(rev) or m['mode']!='both' or m['modelErrors']!='0'
            or int(m['modelCalls'])!=len(rows) or len(raw.splitlines())!=len(rows)):
        raise ValueError('Missing calls, errors or provenance mismatch')
    exact, withheld, missed, unsafe = [], [], [], []
    for (key,q,want,unit),line in zip(rows,raw.splitlines()):
        r = json.loads(line)
        if r['id'] != key or r['path']!='both':
            raise ValueError('Unexpected ID or mode')
        if r['status']=='computed':
            ok = want!='?' and (r['answer'],r.get('unit')) == (want,unit)
            (exact if ok else unsafe).append(key)
        elif r['status']=='clarify' and r['answer']=='UNKNOWN' and r.get('unit') is None:
            (withheld if want=='?' else missed).append(key)
        else:
            raise ValueError('Invalid abstention')
    print(path, 'exact',exact,'missed',missed,'withheld',withheld,'unsafe',unsafe)
    bad |= bool(unsafe)
sys.exit(int(bad))
