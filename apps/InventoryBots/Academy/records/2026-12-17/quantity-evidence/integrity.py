"""Check the scored files and original readbacks. Print only aggregate results."""
import json, hashlib, sys
from pathlib import Path
from collections import Counter

def require(ok, why):
    if not ok: raise ValueError(why)

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def parse(path):
    return [json.loads(r) for r in path.read_text().splitlines()]

def check(record,prior,root):
    for label,revision in [('initial','c57abe73f4a291342479ec298bf4fa53d7bf6b3a'),
                           ('final','595f3147523195af4cdc7f1335c859cbf76109ec')]:
        for name,questions in [('focus',record/'questions.tsv'),('prior',prior.parent/'stock-relationships'/'questions.tsv')]:
            folder=root/label/'cpu'
            path=folder/(name+'.jsonl')
            manifest=json.loads(Path(str(path)+'.manifest.json').read_text())
            require(manifest['revision']==revision and manifest['modelErrors']=='0',name)
            require(manifest['mode']=='both' and manifest['runIndex']=='0',name)
            require(digest(path)==manifest['predictionsSHA256'],name)
            rows=parse(path)
            expected=[r.split('\t') for r in questions.read_text().splitlines()]
            require(len(rows)==len(expected)==len({r['id'] for r in rows}),name)
            for r,(tag,_,n,u,_) in zip(rows,expected):
                require(tag==r['id'],name)
                if r['status']=='computed':
                    require((r['answer'],r['unit'])==(n,u) and n!='?',tag)
                else:
                    require(r['status']=='clarify' and r['answer']=='UNKNOWN' and 'unit' not in r,tag)
            print(label,name,digest(path),Counter(x['status'] for x in rows))
    folder = root/'confirmation'/'cpu'
    for name in ['trial','follow']:
        earlier=parse(prior/'revised'/(name+'.jsonl'))
        now=parse(folder/(name+'.jsonl'))
        require(len(earlier)==len(now)==20,name)
        gained=0
        for a,b in zip(earlier,now):
            if a==b:
                continue
            require('review' not in a and 'review' in b,name+' lost or changed reading')
            gained+=1
        print(name,'additional offers',gained,'check their correctness separately in grade.py')
        require(parse(folder/(name+'-app.jsonl'))==parse(prior/'revised'/(name+'-app.jsonl')),name+' first answer drift')
    require(parse(record/'app.jsonl')==parse(folder/'questions-app.jsonl'),'app change')
    print('All previous confirmed readings and all app responses agree with the baseline.')

if __name__=='__main__':
    check(*map(Path,sys.argv[1:]))
