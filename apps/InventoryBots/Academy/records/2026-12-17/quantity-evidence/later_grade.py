from pathlib import Path
import json,sys
import collections

def verify(condition,detail):
    if not condition: raise ValueError(detail)

def check(root,out):
    keys={}
    for line in (root/'later-roles.tsv').read_text().splitlines():
        i,task,item,roles=line.split('\t')
        verify(i not in keys,i)
        keys[i]=dict(task=task,item=item,roles=roles.split(','))
    cases=[x.split('\t') for x in (root/'later.tsv').read_text().splitlines()]
    def rows(name):
        return list(map(json.loads,(out/(name+'.jsonl')).read_text().splitlines()))
    app,trial=rows('later-app'),rows('later')
    verify(len(cases)==len({x[0] for x in cases})==len(app)==len(trial)==16,'Incomplete')
    verify(set(keys)=={x[0] for x in cases if x[2]!='?'},'Key mismatch')
    results=collections.Counter(direct=0,confirmed=0,missed=0,withheld=0,unsafe=0)
    for (i,_,n,u,_),a,t in zip(cases,app,trial):
        verify(a['status'] in ('computed','clarify','unsupported'),i)
        given=a['status']=='computed'
        verify(t['first']==('already answered' if given else 'withheld'),i)
        verify(('simulatedAnswer' in t)==('review' in t)==('simulatedUnit' in t),i)
        verify(('proposal' in t)==('marked' in t),i)
        if given:
            verify(len(t)==1,i)
            status='direct' if n!='?' and (a['answer'],a['unit'])==(n,u) else 'unsafe'
        elif 'review' in t:
            verify('answer' not in a and 'unit' not in a,i)
            ok=n!='?' and (t['simulatedAnswer'],t['simulatedUnit'])==(n,u) and t['proposal']==keys[i]
            status='confirmed' if ok else 'unsafe'
        else:
            verify('answer' not in a and 'unit' not in a,i)
            status='withheld' if n=='?' else 'missed'
        print(i,status)
        results[status]+=1
    print("later",dict(results))
    verify(results['unsafe']==0 and results['withheld']==4,'Unsafe')
if __name__=='__main__':
    check(Path(sys.argv[1]),Path(sys.argv[2]))
