"""Replay Claude's public PR review probes. Do not load any private set."""
import csv, hashlib, json, subprocess, sys
from pathlib import Path
from collections import Counter
p = Path(sys.argv[1])
src = (p/"probes.tsv").read_bytes()
evidence = (p/"out.jsonl").read_bytes()
if (hashlib.sha256(src).hexdigest()!="9ce63644c67e8edd40200b1cc1451b95f910187ee6ca9b4624495e0ad4875dc4"
        or hashlib.sha256(evidence).hexdigest()!="48fa4ce7ca809716a76ac43a72f78ac39b86b22210c30a6265db5e14255d7415"):
    raise ValueError("Reviewer artifacts changed")
rows = list(csv.reader(src.decode().splitlines(), delimiter="\t"))
original = list(map(json.loads,evidence.splitlines()))
raw = subprocess.run([sys.argv[2]],input="".join(q+"\n" for _,_,q in rows),
                     text=True,capture_output=True,check=True,timeout=90).stdout
actual = list(map(json.loads,raw.splitlines()))
if not (len(rows)==len(original)==len(actual)==len({k for k,_,_ in rows})==50):
    raise ValueError("Incomplete public probes")
result = Counter()
for (k,want,_),old,new in zip(rows,original,actual):
    # Explicit correction in claude-review-pr177.md. Three full trays of seven plus zero.
    if k=="p50":
        want="21"
    keys = ("status","answer","unit")
    if tuple(old.get(f) for f in keys)!=tuple(new.get(f) for f in keys):
        raise ValueError(f"Changed response on {k}")
    if want=="-" and new["status"] in ("clarify","unsupported") and "answer" not in new and "unit" not in new:
        result[new["status"]] += 1
    elif want!="-" and new["status"]=="computed" and new["answer"]==want and new.get("unit"):
        result["exact"] += 1
    else:
        raise ValueError(f"Failed public probe {k}")
print("Public independent review probes after reviewer correction",dict(result))
