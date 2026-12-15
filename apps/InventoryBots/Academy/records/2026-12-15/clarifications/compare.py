"""Check for unexpected decisions or changes, then emit the six text differences."""
from pathlib import Path
import hashlib, json, sys

baseline = Path(__file__).resolve().parent.parent / "natural" / "results.json"
data = Path(sys.argv[1]).read_bytes()
old = json.loads(baseline.read_bytes())["results"]
new = json.loads(data)
changes = {}
if old.keys() != new["results"].keys():
    raise ValueError("Replay all groups, including the original safety controls.")
for group, rows in old.items():
    actual = new["results"][group]
    if len(rows) != len(actual):
        raise ValueError(group)
    for a,b in zip(rows,actual):
        if a == b:
            continue
        if group != "cases" or a["response"]["status"] != "clarify":
            raise ValueError((group,a["id"]))
        reason = b["response"]["explanation"]
        if b != dict(a,response=dict(a["response"],explanation=reason)):
            raise ValueError(a["id"])
        changes[a["id"]] = reason
if set(changes) != {"G6","R5","C5","C6","W5","W6"}:
    raise ValueError("Unexpected set of changes")
print(json.dumps(dict(fingerprint=new["fingerprint"], sha256=hashlib.sha256(data).hexdigest(),
                      changes=changes),indent=2,sort_keys=True))
