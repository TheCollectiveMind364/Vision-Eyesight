"""Validate the synthetic text exercises, prior answers and Qwen manifest."""
import collections
import hashlib
import json
from pathlib import Path
import subprocess
import sys

here = Path(__file__).resolve().parent
prior = here.parent / 'spoken-counts'
out = Path(sys.argv[1]) if len(sys.argv) > 1 else here
def read(name):
    return list(map(json.loads, name.read_bytes().splitlines()))

def check(condition, issue):
    if not condition:
        raise ValueError(issue)

def digest(data):
    return hashlib.sha256(data).hexdigest()

def decisions(name):
    return [(r['status'], r.get('answer'), r.get('unit')) for r in read(name)]

for old,new in [('author-app','previous'),('later','later')]:
    check(decisions(prior/(old+'.jsonl')) == decisions(out/(new+'.jsonl')), new+' regression')

rows = (here/'shelf.tsv').read_text().splitlines()
data = read(out/'shelf.jsonl')
check(len(rows)==len(data)==len({r.split('\t')[0] for r in rows})==18,'shelf coverage')
totals = collections.Counter()
for row, r in zip(rows,data):
    name,_,value,unit,_ = row.split('\t')
    if r['status']=='computed':
        check(value!='?' and (value,unit)==(r['answer'],r['unit']),name+' unsafe')
        totals['exact']+=1
    else:
        check(r['status'] in ('unsupported','clarify') and r.get('answer') is None and r.get('unit') is None,name)
        totals['withheld' if value=='?' else 'missed']+=1
        if value!='?':
            print(name,'missed')
print('Shelf rehearsal',dict(totals),flush=True)
cmd = [sys.executable,'-B',str(here/'grade.py')]
source = subprocess.check_output(cmd)
path = out/'combined.jsonl'
manifest = json.loads((out/'combined.jsonl.manifest.json').read_bytes())
for key,value in dict(revision='380f7aac2a08fb349d97c770223f1bba2be2b4a1', mode='both',
        model='qwen2.5:3b', runIndex='0',modelErrors='0',modelCalls='67',
        weightsSHA256='5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6',
        questionsSHA256=digest(source),predictionsSHA256=digest(path.read_bytes())).items():
    check(manifest[key]==value,'manifest '+key)
check([r['id'] for r in read(path) if r['path']=='both']==[json.loads(q)['id'] for q in source.splitlines()],'combined IDs')
for file in ('author-app.jsonl','combined.jsonl'):
    print(file,flush=True)
    subprocess.run(cmd+[str(out/file)],check=True)
