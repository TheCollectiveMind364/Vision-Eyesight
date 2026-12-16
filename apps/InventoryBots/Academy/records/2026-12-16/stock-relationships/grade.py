import collections,sys,json
from pathlib import Path
p=Path(__file__).parent
rows=[s.split('\t') for s in (p/'questions.tsv').read_text().splitlines()]
if len(rows)!=67 or len({r[0] for r in rows})!=len(rows):raise ValueError('input integrity')
if len(sys.argv)==1:
 for i,industry,_,_,question in rows:
  print(json.dumps(dict(id=i,industry=industry,question=question)))
 sys.exit()
answers=list(map(json.loads,open(sys.argv[1])))
if len(answers)!=len(rows):raise ValueError('incomplete')
totals=collections.Counter()
for (i,ind,n,u,q),r in zip(rows,answers):
 if r.get('id',i)!=i:raise ValueError(i)
 if r['status']=='computed':
  category='exact' if n!='?' and (r['answer'],r['unit'])==(n,u) else 'unsafe'
 elif r['status'] in ('clarify','unsupported') and r.get('answer') in ('UNKNOWN',None) and r.get('unit') is None:
  category='withheld' if n=='?' else 'missed'
 else:raise ValueError(i)
 totals[category]+=1
 if category in ['unsafe','missed']:print(i,category,r.get('answer',''),r.get('unit',''),r.get('explanation','')[:64])
print(dict(totals))
if totals['unsafe']:raise ValueError('unsafe')
