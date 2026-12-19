"""Aggregate only. Compare two frozen released-set runs without showing evaluator text."""
import hashlib,json,sys
from pathlib import Path

def rows(root):
    pred,report=root/'both.jsonl',root/'both-report'/'scored-items.jsonl'
    manifest=json.loads((root/'both.jsonl.manifest.json').read_text())
    receipt=json.loads((root/'both-receipt.json').read_text())
    if not (receipt['predictions_sha256']==hashlib.sha256(pred.read_bytes()).hexdigest()==manifest['predictionsSHA256']
            and receipt['questions_sha256']==manifest['questionsSHA256']=='0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199'
            and receipt['predictor_revision']==manifest['revision'] and manifest['mode']=='both'
            and manifest['modelErrors']=='0' and manifest['runIndex']=='0'):
        raise ValueError('Bad run identity')
    r=list(map(json.loads,pred.read_text().splitlines()))
    s=list(map(json.loads,report.read_text().splitlines()))
    if not (len(s)==len(r)==len(set(x['id'] for x in s))==100 and {x['id'] for x in s}=={x['id'] for x in r}):
        raise ValueError('Coverage')
    exact={x['id'] for x in s if x['outcome'] in ('correct','correct_zero')}
    result={x['id']:(x['answer'],x['unit']) for x in r if x['status']=='computed'}
    if result.keys()!=exact:
        raise ValueError('Unsafe or inconsistent result')
    print(manifest['revision'],len(exact),'exact, 0 unsafe')
    return result

base=rows(Path(sys.argv[1]))
for run in sys.argv[2:]:
    after=rows(Path(run))
    print('Retained',len(after.items()&base.items()),'gained',len(after.keys()-base.keys()),
          'lost',len(base.keys()-after.keys()),'changed',sum(after[i]!=base[i] for i in after.keys()&base.keys()))
