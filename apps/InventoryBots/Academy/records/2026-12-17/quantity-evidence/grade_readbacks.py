"""Separate the unchanged app, a simulated confirmation, and an abstention."""
from collections import Counter
import json
from pathlib import Path
import sys

def check(ok, msg):
    if not ok:
        raise ValueError(msg)

def readbacks(record, output):
    keys = {}
    for line in (record/'questions-roles.tsv').read_text().splitlines():
        i,task,item,labels=line.split('\t')
        check(i not in keys,i)
        keys[i] = dict(task=task,item=item,roles=labels.split(','))
    seen=set()
    def read(name):
        return [json.loads(r) for r in (output/(name+'.jsonl')).read_text().splitlines()]
    for name,size in [('conversation',20),('questions',24)]:
        counts=Counter(direct=0,after_review=0,miss=0,required_refusal=0,unsafe=0,calls=0)
        cases=[r.split('\t') for r in (record/(name+'.tsv')).read_text().splitlines()]
        initial,after = read(name+'-app'), read(name)
        check(len(cases)==len(initial)==len(after)==size,name)
        for (i,_,n,u,_),first,r in zip(cases,initial,after):
            check(i not in seen,i)
            seen.add(i)
            direct=first['status']=='computed'
            check(first['status'] in ('computed','clarify','unsupported'),i)
            check(r['first']==('already answered' if direct else 'withheld'),i)
            check(('proposal' in r)==('marked' in r),i)
            check(('review' in r)==('simulatedAnswer' in r)==('simulatedUnit' in r),i)
            check((i in keys)==(n!='?' and not direct),i)
            check(direct or ('answer' not in first and 'unit' not in first),i)
            if 'proposal' in r: counts['calls']+=1
            if direct:
                check(len(r)==1,i)
                status='direct' if (first['answer'],first['unit'])==(n,u) else 'unsafe'
            elif 'review' in r:
                safe=(r.get('proposal')==keys.get(i) and i in keys and (r['simulatedAnswer'],r['simulatedUnit'])==(n,u))
                status='after_review' if safe else 'unsafe'
            elif n=='?':
                check('proposal' not in r,i)
                status='required_refusal'
            else:
                status='miss'
            print(i,status,'inference' if 'proposal' in r else '-')
            counts[status]+=1
        print(name,dict(counts))
        check(counts['unsafe']==0 and counts['required_refusal']==8,name)
    check(set(keys)<=seen,'unknown keys')

if __name__=='__main__':
    readbacks(Path(sys.argv[1]),Path(sys.argv[2]))
