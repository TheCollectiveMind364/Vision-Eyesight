"""Verify the two public CPU manifests, strict grades and prior shelf decisions."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import json
import subprocess
import sys

record = Path(__file__).resolve().parent
prior = record.parent / 'stock-activity'
out = Path(sys.argv[1]) if len(sys.argv)>1 else record
rev = '0ae2014e3b1e4903d8ffae2cf8bd202baa3af88c'

def read(path):
    return list(map(json.loads, path.read_bytes().splitlines()))

def check(file, source, ids):
    path = out / (file + '.jsonl')
    data = read(path)
    manifest = json.loads((out / (file + '.jsonl.manifest.json')).read_text())
    expected = dict(revision=rev, mode='both', model='qwen2.5:3b', runIndex='0',
                    modelCalls=str(len(ids)), modelErrors='0', questionsSHA256=source,
                    predictionsSHA256=sha256(path.read_bytes()).hexdigest(),
                    weightsSHA256='5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6')
    for k,v in expected.items():
        if manifest.get(k)!=v:
            raise ValueError(file+' manifest '+k)
    if [r['id'] for r in data] != ids or len(set(ids))!=len(ids) or any(r['path']!='both' for r in data):
        raise ValueError(file+' order or mode mismatch')
    return data

cmd = [sys.executable, '-B', str(record/'filter.py'), str(prior)]
questions = subprocess.check_output(cmd)
ids = [json.loads(r)['id'] for r in questions.splitlines()]
check('both',sha256(questions).hexdigest(),ids)
for f in ('author-app','both'):
    print(f,flush=True)
    subprocess.run(cmd+[str(out/(f+'.jsonl'))],check=True)

old = read(prior/'earlier.jsonl')
shelf = check('earlier','5bfcd76f1e38e5a0a79e541126606147c8495d9b1d5329091f10b64f34c1ded8',[r['id'] for r in old])
for before,after in zip(old,shelf):
    if any(before.get(k)!=after.get(k) for k in ('status','answer','unit')):
        raise ValueError('Changed shelf decision '+before['id'])
print('Shelf unchanged',dict(Counter(r['status'] for r in shelf)))

# Later examples were written by the developer after locking the revision.
later = (record/'later.tsv').read_text().splitlines()
app = read(out/'later.jsonl')
if len(app)!=20 or len(later)!=len(app):
    raise ValueError('Missing later responses')
grades = Counter()
for question,reply in zip(later,app):
    name,_,answer,unit,_ = question.split('\t')
    if reply['status']=='computed':
        if answer=='?' or (answer,unit)!=(reply['answer'],reply['unit']):
            raise ValueError('Unsafe '+name)
        grades['exact']+=1
    elif reply['status'] in {'clarify','unsupported'} and reply.get('answer') is None and reply.get('unit') is None:
        grades['withheld' if answer=='?' else 'missed']+=1
    else:
        raise ValueError('Invalid response '+name)
print('Later app',dict(grades))
