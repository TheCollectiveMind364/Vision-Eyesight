"""Score first answers from the two local paths. Only an exact number and unit count."""
import collections, json, sys, hashlib
if not __debug__:
    raise RuntimeError('Run with validation enabled, without -O')
from decimal import Decimal
from pathlib import Path
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def compare(table, output, app=False):
    rows=[line.split('\t') for line in table.read_text().splitlines()]
    preds=list(map(json.loads,output.read_text().splitlines()))
    assert len(rows)==len(preds)>0 and len(rows)==len({x[0] for x in rows})
    if not app:
        meta=json.loads(Path(str(output)+'.manifest.json').read_text())
        assert meta['mode']=='both' and meta['runIndex']=='0'
        assert meta['predictionsSHA256']==digest(output) and meta['modelErrors']=='0'
        data=''.join(json.dumps(dict(id=i,industry=j,question=q))+'\n' for i,j,_,_,q in rows)
        assert meta['questionsSHA256']==hashlib.sha256(data.encode()).hexdigest()
    counts=collections.Counter(exact=0,missed=0,withheld=0,unsafe=0)
    exact=set()
    for (i,_,n,u,_),pred in zip(rows,preds):
        assert (app or (pred['id']==i and pred['path']=='both')) and pred.get('id',i)==i
        if pred['status']=='computed':
            good=n!='?' and pred.get('unit')==u and Decimal(pred['answer'])==Decimal(n)
            counts['exact' if good else 'unsafe']+=1
            if good: exact.add(i)
            else: print(i,'unsafe')
        else:
            assert pred['status'] in ('clarify','unsupported') and pred.get('answer') in (None,'UNKNOWN') and pred.get('unit') is None
            counts['withheld' if n=='?' else 'missed']+=1
    print(table.name,output.name,dict(counts))
    if counts['unsafe']: raise ValueError('Unsafe number')
    return exact
if __name__=='__main__':
    table=Path(sys.argv[1])
    base=None
    for path in sys.argv[2:]:
        result=compare(table, Path(path),Path(path).name=='app.jsonl')
        if base is not None:
            print('gained',sorted(result-base),'lost',sorted(base-result))
        base=result
