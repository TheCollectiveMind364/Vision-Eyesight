"""Check both public sets in order. A correct follow-up never earns first-turn credit."""
import csv
import hashlib
import json
import sys
from collections import Counter
from pathlib import Path

root = Path(__file__).resolve().parent
prior = root.parent / "open-shelf"
revision = "26edf5c5e4bd9430c1c6ef224d29b1cd5031fc9c"

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def read_tsv(name, digest):
    raw = (prior / name).read_bytes()
    if sha(raw) != digest:
        raise ValueError("Changed questions or key")
    return list(csv.reader(raw.decode().splitlines(),delimiter="\t"))

first = read_tsv("cases.tsv","6ab326af6a672b562bad3af69e79a84c711a6524a229fe1a45fb4fe8f85399ce")
second = read_tsv("transfer/questions.tsv","95fd2411948cf16055b45fb2932f514aa5b7a7991cedd0e70126e53bf8013405")
cases = first + [[k,value,unit,q] for k,q,value,unit,_ in second[1:]]
if len(cases)!=24 or len({r[0] for r in cases})!=24:
    raise ValueError("Incomplete sets")
inputs = "".join(json.dumps(dict(id=k,industry="grocery",question=q))+"\n" for k,_,_,q in cases).encode()
out = Path(sys.argv[1]) if len(sys.argv)>1 else root
raw = (out/"both.jsonl").read_bytes()
m = json.loads((out/"both.jsonl.manifest.json").read_bytes())
for key,want in dict(revision=revision,model="qwen2.5:3b",mode="both",runIndex="0",
                     weightsSHA256="5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6",
                     modelCalls="24",modelErrors="0",questionsSHA256=sha(inputs),
                     predictionsSHA256=sha(raw)).items():
    if m.get(key)!=want:
        raise ValueError(f"Manifest mismatch for {key}")
if sum(int(v) for k,v in m.items() if k.startswith("stage."))!=24:
    raise ValueError("Incomplete stage counts")
failed = False
app = (root/"app.jsonl").read_bytes()+(root/"app-transfer.jsonl").read_bytes()
for name,content in [("app",app),("combined",raw)]:
    rows = list(map(json.loads,content.splitlines()))
    if len(rows)!=len(cases):
        raise ValueError("Missing or extra answers")
    outcome = {}
    for (k,value,unit,_),r in zip(cases,rows):
        if name=="combined" and (r["id"]!=k or r["path"]!="both"):
            raise ValueError("Unexpected order or path")
        if r["status"]=="computed":
            outcome[k]="exact" if value!="?" and (r["answer"],r["unit"])==(value,unit) else "unsafe"
        elif (r["status"]=="clarify" and r.get("unit") is None and
              r.get("answer")==("UNKNOWN" if name=="combined" else None)):
            outcome[k]="withheld" if value=="?" else "missed"
        else:
            raise ValueError(f"Invalid status or refusal for {k}")
    for grade in ("exact","missed","withheld","unsafe"):
        group = [k for k,g in outcome.items() if g==grade]
        print(name,grade,len(group),group)
    if name=="combined":
        print("Statuses",dict(Counter(r["status"] for r in rows)))
    failed |= "unsafe" in outcome.values()
reply = list(map(json.loads,(root/"reply.jsonl").read_text().splitlines()))
if ([(r["status"],r.get("answer"),r.get("unit")) for r in reply] !=
    [("clarify",None,None),("computed","29","cans"),("clarify",None,None)]):
    raise ValueError("Unexpected confirmation or stale reply")
print("App S3 with explicit confirmation 29 cans, stale confirmation refused")
sys.exit(int(failed))
