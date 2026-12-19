from pathlib import Path
import json,sys,collections
d,out=map(Path,sys.argv[1:])
table=[line.split('\t') for line in (d/'measures.tsv').read_text().splitlines()]
def rows(file):
    return [json.loads(line) for line in (out/file).read_text().splitlines()]
first,second=rows('measures-app.jsonl'),rows('measures.jsonl')
def require(condition,why):
    if not condition: raise ValueError(why)
require(len(table)==len(first)==len(second)==len({r[0] for r in table})==12,'coverage')
totals=collections.Counter(direct=0,confirmed=0,missed=0,withheld=0)
for (tag,_,answer,unit,_),a,r in zip(table,first,second):
    direct = a['status']=='computed'
    require(a['status'] in ('computed','clarify','unsupported') and
            r['first']==('already answered' if direct else 'withheld'),tag)
    require(('review' in r)==('simulatedAnswer' in r)==('simulatedUnit' in r),tag)
    if direct:
        require(answer!='?' and (a['answer'],a['unit'])==(answer,unit) and len(r)==1,tag)
        status='direct'
    else:
        require('answer' not in a and 'unit' not in a,tag)
        if 'review' in r:
            roles=['portion','stock'] if tag in ('M02','M04','M06') else ['stock','portion']
            require(answer!='?' and (r['simulatedAnswer'],r['simulatedUnit'])==(answer,unit),tag)
            require(r['proposal']==dict(task='portions',item=unit,roles=roles),tag)
            status='confirmed'
        elif answer=='?':
            require('proposal' not in r,tag)
            status='withheld'
        else: status='missed'
    totals[status]+=1
    print(tag,status)
require(totals['withheld']==6,'required refusals')
print('measures',dict(totals))
