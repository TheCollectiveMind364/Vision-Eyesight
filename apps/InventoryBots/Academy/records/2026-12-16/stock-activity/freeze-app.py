from pathlib import Path
import subprocess,sys,json,hashlib,datetime,collections
q,exe,out,rev=sys.argv[1:]
qs=Path(q).read_bytes()
sha=lambda b:hashlib.sha256(b).hexdigest()
assert sha(qs)=="0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199"
entries=list(map(json.loads,qs.splitlines()))
assert len(entries)==len({r["id"] for r in entries})==100
assert sorted(collections.Counter(r["industry"] for r in entries).values())==[20]*5
assert all(set(r)=={"id","industry","question"} and r["question"].strip() and '\n' not in r["question"] and '\r' not in r["question"] for r in entries)
stream="".join(r["question"]+"\n" for r in entries).encode()
raw=subprocess.run([exe],input=stream,stdout=subprocess.PIPE,check=True).stdout
root=Path(out)
with (Path(exe).parent/"student-raw.jsonl").open("xb") as f: f.write(raw)
responses=list(map(json.loads,raw.splitlines()))
assert len(responses)==len(entries)
pred=b""
for q,a in zip(entries,responses):
    row=dict(id=q["id"],path="app",answer="UNKNOWN")
    row.update(a)
    pred+=(json.dumps(row,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n').encode()
manifest=dict(questionsSHA256=sha(qs),predictionsSHA256=sha(pred),revision=rev,mode="app",
              predictor="Academy/Student.swift Gate.practice",state="each question independent",
              modelCalls="0",modelErrors="0",runIndex="0",questionCount=len(entries),
              utc=datetime.datetime.now(datetime.timezone.utc).isoformat())
with (root/"app.jsonl").open("xb") as f:f.write(pred)
with (root/"app.jsonl.manifest.json").open("x") as f:json.dump(manifest,f,sort_keys=True,indent=2)
