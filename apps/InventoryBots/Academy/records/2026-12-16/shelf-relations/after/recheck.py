"""Require intact inputs and units, and compare the post-review results with the frozen shelf data."""
import json, sys, hashlib
from pathlib import Path
from collections import Counter
folder = Path(__file__).resolve().parent
prior = folder.parent
run = Path(sys.argv[1]) if len(sys.argv)>1 else folder
rev = "e6443f2d6d1a836247b16bb750deaad12a33f4e9"
def digest(raw):
    return hashlib.sha256(raw).hexdigest()
def read(p):
    return list(map(json.loads,p.read_bytes().splitlines()))
def check(name, expected_hash, n):
    f = run/(name+".jsonl")
    m = json.loads((run/(name+".jsonl.manifest.json")).read_bytes())
    for key,value in dict(revision=rev,mode="both",model="qwen2.5:3b",runIndex="0",
                          modelCalls=str(n),modelErrors="0",questionsSHA256=expected_hash,
                          weightsSHA256="5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6",
                          predictionsSHA256=digest(f.read_bytes())).items():
        if m.get(key)!=value: raise ValueError(key)
    rows=read(f)
    if len(rows)!=n or len(set(r["id"] for r in rows))!=n or any(r["path"]!="both" for r in rows):
        raise ValueError("Incomplete labels or wrong path")
    return rows
def compare(old,new):
    if len(old)!=len(new):raise ValueError("Incomplete results")
    for i,(a,b) in enumerate(zip(old,new)):
        if any(a.get(k)!=b.get(k) for k in ("id","status","answer","unit")):
            raise ValueError(f"Changed decision at row {i+1}")
    return dict(Counter(r["status"] for r in new))
base=read(prior/"both.jsonl")
both=check("both","5bfcd76f1e38e5a0a79e541126606147c8495d9b1d5329091f10b64f34c1ded8",24)
print("Combined shelf outcomes unchanged",compare(base,both))
files=["app.jsonl","app-transfer.jsonl"]
print("App shelf outcomes unchanged",compare(sum((read(prior/f) for f in files),[]),
                                            sum((read(folder/f) for f in files),[])))
questions=folder/"pair-input.jsonl"
pairs=check("pairs",digest(questions.read_bytes()),4)
if [r["id"] for r in pairs]!=[q["id"] for q in read(questions)]:
    raise ValueError("Unexpected IDs")
expected={"extra":("94","openRemainder"),"included":("83","includedRemainder"),
          "incomplete":(None,None),"conflict":(None,None)}
for r in pairs:
    answer,role=expected[r["id"]]
    if answer is None:
        if (r["status"],r.get("answer"),r.get("unit"))!=("clarify","UNKNOWN",None):
            raise ValueError(r["id"])
    elif ((r["status"],r["answer"],r["unit"])!=("computed",answer,"pens")
          or "q2:"+role not in r["explanation"]):
        raise ValueError(r["id"])
    print(r["id"],r["status"],r.get("answer"),r.get("unit","-"))
