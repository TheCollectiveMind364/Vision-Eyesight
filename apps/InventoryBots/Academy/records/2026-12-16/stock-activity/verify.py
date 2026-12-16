"""Check the public exercises and the locked CPU run. No independent key required."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import json
import subprocess
import sys

here = Path(__file__).resolve().parent
run = Path(sys.argv[1]) if len(sys.argv) > 1 else here
code = "112b6d56a6b59571b0c708e02dd154ccc3083184"
weights = "5ee4f07cdb9beadbbb293e85803c569b01bd37ed059d2715faa7bb405f31caa6"

def require(condition, message):
    if not condition:
        raise ValueError(message)

def rows(path):
    return [json.loads(line) for line in path.read_bytes().splitlines()]

def digest(raw):
    return sha256(raw).hexdigest()

def combined(name, source, ids):
    f = run / (name + ".jsonl")
    meta = json.loads(Path(str(f) + ".manifest.json").read_bytes())
    for k, v in dict(revision=code, mode="both", model="qwen2.5:3b", runIndex="0",
                     modelCalls=str(len(ids)), modelErrors="0", questionsSHA256=source,
                     weightsSHA256=weights, predictionsSHA256=digest(f.read_bytes())).items():
        require(meta.get(k) == v, name+" manifest "+k)
    out = rows(f)
    require([r["id"] for r in out] == ids and len(ids) == len(set(ids)), name+" IDs")
    require(all(r["path"] == "both" for r in out), name+" mode")
    return out

key = {}
for n, file in [(24, "examples.tsv"), (12, "transfer.tsv")]:
    lines = (here / file).read_text().splitlines()
    require(len(lines) == n, file)
    for line in lines:
        uid, _, answer, unit, _ = line.split("\t")
        require(uid not in key and ((answer == "?") == (unit == "-")), uid)
        key[uid] = (answer, unit)

def grade(name, results):
    require(len(results) == len(key), "incomplete " + name)
    for label, slot in [("development", slice(24)), ("later", slice(24, None))]:
        counts, missed = Counter(), []
        for uid, r in list(zip(key, results))[slot]:
            expected, unit = key[uid]
            if r["status"] == "computed":
                require((r.get("answer"), r.get("unit")) == (expected, unit)
                        and expected != "?", "unsafe " + name + " " + uid)
                counts["exact"] += 1
            else:
                require(r["status"] in {"clarify", "unsupported"}
                        and r.get("answer") in {None,"UNKNOWN"} and not r.get("unit"), uid)
                if expected == "?":
                    counts["withheld"] += 1
                else:
                    missed.append(uid)
        print(name, label, dict(counts), "misses", missed)

data = subprocess.check_output([sys.executable, "-B", str(here / "input.py")])
grade("app", rows(run / "local-answers.jsonl"))
grade("combined", combined("both", digest(data), list(key)))
previous = rows(here.parent / "shelf-relations/after/both.jsonl")
earlier = combined("earlier", "5bfcd76f1e38e5a0a79e541126606147c8495d9b1d5329091f10b64f34c1ded8",
                   [r["id"] for r in previous])
for old, new in zip(previous, earlier):
    require(all(old.get(k) == new.get(k) for k in ("id", "status", "answer", "unit")),
            "earlier shelf comparison " + old["id"])
print("Previous shelf decisions", dict(Counter(r["status"] for r in earlier)))
