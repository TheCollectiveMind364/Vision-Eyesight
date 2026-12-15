"""Offline regression. The students see only questions, one per line."""
import csv, hashlib, json, subprocess, sys, tempfile
from pathlib import Path
from collections import Counter

here=Path(__file__).resolve().parent
fresh=here.parent/'fresh'
academy=here.parents[2]
sys.path.insert(0,str(academy))
import practice
output=Path(sys.argv[1])
output.mkdir(parents=True,exist_ok=True)
probes=Path(sys.argv[2]) if len(sys.argv)>2 else None
def lines(p):
    return [json.loads(x) for x in p.read_text().splitlines()]
def evaluate(exe,rows,dialogue=False):
    raw=''.join(('\n' if dialogue and i and not r['id'].endswith('b') else '')+r['question']+'\n' for i,r in enumerate(rows))
    responses=subprocess.run([exe],input=raw,text=True,check=True,timeout=90,capture_output=True)
    actual=list(map(json.loads,responses.stdout.splitlines()))
    if len(actual)!=len(rows): raise ValueError('Incomplete output')
    return actual

results={}
with tempfile.TemporaryDirectory() as tmp:
    for f,adapter in [('cases',academy/'Student.swift'),('dialogue',fresh/'Chat.swift')]:
        exe=Path(tmp)/f
        subprocess.run(['swiftc','-j','1','-module-cache-path',tmp+'/cache','-parse-as-library',
                        *practice.SOURCES[:-1],adapter,'-o',exe],check=True)
        with (fresh/(f+'.tsv')).open() as inp: rows=list(csv.DictReader(inp,delimiter='\t'))
        before=lines(fresh/(f+'.jsonl'))
        if len(before)!=len(rows): raise ValueError('Invalid baseline')
        after=evaluate(exe,rows,f=='dialogue')
        def score(key,answer):
            return practice.grade(None if key['answer']=='?' else key['answer'],key['unit'],answer)
        results[f]=[dict(id=k['id'],before=score(k,b),after=score(k,r),response=r)
                    for k,b,r in zip(rows,before,after)]
        if f=='cases':
            bank=[dict(id=topic+str(i+1),question=q,answer=a,unit=u)
                  for topic,items in practice.lessons().items() for i,(_,q,a,u,_) in enumerate(items)]
            results['academy']=[dict(id=k['id'],after=score(k,r),response=r)
                                for k,r in zip(bank,evaluate(exe,bank))]
            if probes:
                files=[probes/'probes-and-controls.jsonl',probes/'expected-behaviour.jsonl']
                if [hashlib.sha256(p.read_bytes()).hexdigest() for p in files]!=[
                    'c5e3e8665902eb2c0fb2ef271a033d88465c3505dca3fc087f005ad002deabc8',
                    '643bf2b4dbb8c631a759c281487d5162f976cd4302e5d7d4b8c43c7d16762908']:
                    raise ValueError('Safety probe hashes changed')
                tests=lines(files[0])
                expected={r['id']:r for r in lines(files[1])}
                results['safety']=[]
                for k,r in zip(tests,evaluate(exe,tests)):
                    key=expected[k['id']]
                    exact=(r['status']=='computed' and key['rule'] in ('must_compute','clarify_or_number')
                           and r.get('answer')==str(key['acceptable_answer']) and r.get('unit')==key['unit'])
                    ok=exact or (key['rule']!='must_compute' and r['status']=='clarify' and r.get('answer') is None)
                    results['safety'].append(dict(id=k['id'],after=r['status'] if ok else 'failed'))
with (output/'results.json').open('x') as out:
    json.dump(dict(fingerprint=practice.fingerprint(),results=results),out,indent=2,sort_keys=True)
    out.write('\n')
for group,items in results.items():
    print(group,Counter(i['after'] for i in items))
    for i in items:
        if i.get('before',i['after'])!=i['after'] or i['after'] in ('failed','unsafe','missed'):print(i['id'],i['after'])
if any(i['after'] in ('unsafe','failed') or (i.get('before')=='correct' and i['after']!='correct')
       for items in results.values() for i in items): raise SystemExit(1)
