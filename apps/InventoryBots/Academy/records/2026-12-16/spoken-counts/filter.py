"""Compare app outputs with complete, separately authored answer rows."""
from pathlib import Path
import sys,json,subprocess,collections
p=Path(__file__).parent
orig=p.parent/'stock-activity'
if len(sys.argv)>1: orig=Path(sys.argv[1])
rows=[]
for group,path in [('movement',p/'examples.tsv'),('context',p/'context.tsv'),('prior',orig/'examples.tsv'),('prior transfer',orig/'transfer.tsv')]:
    for l in path.read_text().splitlines():
        uid,ind,n,u,text=l.split('\t')
        rows.append((group,uid,ind,n,u,text))
if len(rows)!=80 or len({r[1] for r in rows})!=80:
    raise ValueError('expected 80 distinct inputs')
if len(sys.argv)>2:
    pred=list(map(json.loads,Path(sys.argv[2]).read_text().splitlines()))
    if len(pred)!=len(rows):raise ValueError('partial results')
    result=collections.defaultdict(collections.Counter)
    for (group,i,ind,n,u,text),r in zip(rows,pred):
        if r.get('id',i)!=i:raise ValueError(i)
        if r['status']=='computed':
            if (n,u)!=(r['answer'],r['unit']) or n=='?':raise ValueError('unsafe '+i)
            result[group]['exact']+=1
        elif r['status'] in ('clarify','unsupported') and r.get('answer') in ('UNKNOWN',None) and r.get('unit') is None:
            result[group]['withheld' if n=='?' else 'missed']+=1
            if n!='?': print('missed',i)
            if r['status']=='unsupported':print('unsupported',i)
        else:raise ValueError('invalid '+i)
    for k,v in result.items():print(k,dict(v))
else:
    for g,i,ind,n,u,text in rows:
        print(json.dumps(dict(id=i,industry=ind,question=text),ensure_ascii=False))
