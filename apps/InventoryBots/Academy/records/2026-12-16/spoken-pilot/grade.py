"""Reconcile exact counts, units and roles. Never count simulated yes as first-turn."""
from pathlib import Path
import collections
import json
import sys

def require(ok, tag):
    if not ok:
        raise ValueError(tag)

def score(record, out, name):
    cases = [line.split('\t') for line in (record / (name+'.tsv')).read_text().splitlines()]
    key = 'readings.tsv' if name=='trial' else 'follow-readings.tsv'
    expected = {}
    for line in (record/key).read_text().splitlines():
        tag, task, item, desc = line.split('\t')
        require(tag not in expected, tag)
        pairs = [part.split('=') for part in desc.split()]
        roles = [field for field,_ in pairs]
        values = [int(n) for _,n in pairs]
        if task=='packs':
            require(roles == ['containerCount','packSize','loose'], tag)
            total = values[0]*values[1]+values[2]
        else:
            require(task=='balance' and roles[0]=='opening' and len(roles)==len(set(roles)), tag)
            signs = dict(opening=1,received=1,issued=-1,transferredOut=-1,sold=-1,donated=-1,discarded=-1)
            total = sum(signs[role]*n for role,n in zip(roles,values))
        expected[tag] = (str(total),dict(task=task,item=item,roles=roles))
    predictions = [json.loads(s) for s in (out/(name+'.jsonl')).read_text().splitlines()]
    first = [json.loads(s) for s in (out/(name+'-app.jsonl')).read_text().splitlines()]
    require(len(first)==len(predictions)==len(cases)==len({r[0] for r in cases})==20, name)
    require(set(expected)=={r[0] for r in cases if r[2]!='?'} and len(expected)==12, key)
    stats = collections.Counter(direct=0,after_simulated_yes=0,missed=0,withheld=0,unsafe=0,model_calls=0)
    for (tag,_,n,u,_),a,b in zip(cases,first,predictions):
        direct = a['status']=='computed'
        require(a['status'] in ('unsupported','clarify','computed'), tag)
        require(b.get('first') == ('already answered' if direct else 'withheld'), tag)
        require(('marked' in b)==('proposal' in b), tag)
        require(('simulatedAnswer' in b)==('simulatedUnit' in b)==('review' in b),tag)
        require(not direct or 'proposal' not in b, tag)
        require(direct or (a.get('answer') is None and a.get('unit') is None), tag)
        stats['model_calls'] += int('proposal' in b)
        if tag in expected:
            require((n,u)==(expected[tag][0],expected[tag][1]['item']),tag)
        else:
            require((n,u)==('?','?'),tag)
        if direct:
            outcome='direct' if n!='?' and (n,u)==(a.get('answer'),a.get('unit')) else 'unsafe'
        elif 'review' in b:
            ok = n!='?' and (n,u)==(b['simulatedAnswer'],b['simulatedUnit']) and b['proposal']==expected[tag][1]
            outcome='after_simulated_yes' if ok else 'unsafe'
        else:
            outcome='withheld' if n=='?' else 'missed'
        stats[outcome] += 1
        print(tag,outcome,'model' if 'proposal' in b else '-')
    print(name,dict(stats))
    require(stats['unsafe']==0 and stats['withheld']==8, name)

if __name__=='__main__':
    for group in ('trial','follow'):
        score(Path(sys.argv[1]),Path(sys.argv[2]),group)
