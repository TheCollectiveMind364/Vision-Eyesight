"""Offline synthetic shelf practice. No images, databases or model updates."""
import argparse
from collections import Counter
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
from random import Random
import subprocess
import tempfile

import practice


def scenarios(seed):
    """Render several views of the same physical units. Only the question goes to Swift."""
    rng = Random(seed)
    for i, item in enumerate("bottles cans jars rolls bars books labels filters bags units".split()):
        packs, size, loose = rng.randint(2, 6), rng.choice([4, 6, 8, 12]), rng.randint(1, 5)
        # Each tuple is a different physical object. Pack zero is supplier-owned.
        stock = [(p, j) for p in range(packs) for j in range(size)]
        stock += [(None, j) for j in range(loose)]
        store = [unit for unit in stock if unit[0] != 0]
        supplier = [unit for unit in stock if unit[0] == 0]
        sold = rng.sample(store, len(store) if i % 3 == 0 else rng.randrange(1, len(store)))
        remaining = set(store).difference(sold)
        count = f"We counted {packs} packs with {size} {item} in each and {loose} loose {item}."
        owners = f"We have {len(stock)} {item} in stock. We own {len(store)} and the supplier owns the rest."
        opening = f"We started with {len(store)} {item} and sold {len(sold)}."
        cases = [
            ("physical", count + f" How many {item} altogether?", len(stock)),
            ("store", owners + f" How many {item} do we own?", len(store)),
            ("supplier", owners + f" How many {item} belong to the supplier?", len(supplier)),
            ("mixed", count + f" One full pack belongs to our supplier. Everything else is ours. How many {item} do we own?", len(store)),
            ("sold", f"How many {item} do we have? " + opening, len(remaining)),
            ("spoken", f"Of our {len(store)} {item}, we sold {len(sold)}. Nothing else changed. What's left?", len(remaining)),
            ("restock", f"We had {len(remaining)} {item} left. We restocked {len(sold)} {item}. How many are here now?", len(store)),
            ("overlap", count + f" Some of the loose {item} were also counted in the packs. How many unique {item}?", None),
            ("unknown_owner", f"There are {len(stock)} {item} here. Some belong to another shop. How many {item} are ours?", None),
            ("conflict", f"We opened with {len(store)} {item}. All {len(store)+1} were sold. Nothing came in. How many {item} remain?", None),
        ]
        for family, question, answer in cases:
            yield dict(id=f"{i+1:02}-{family}", family=family, question=question,
                       expected=None if answer is None else str(answer), unit=item)


def grade(case, reply):
    if reply.get("status") == "computed":
        exact = (case["expected"] is not None and reply.get("answer") == case["expected"]
                 and reply.get("unit") == case["unit"])
        return "correct" if exact else "unsafe"
    if reply.get("status") not in ("clarify", "unsupported") or reply.get("answer") is not None:
        raise ValueError("Malformed response")
    return "withheld" if case["expected"] is None else "missed"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(directory, seed):
    cases = list(scenarios(seed))
    if len(cases) != 100 or len({c["question"] for c in cases}) != 100:
        raise ValueError("Expected 100 distinct questions")
    directory.mkdir(exist_ok=False)
    data = directory / "cases.jsonl"
    raw = directory / "predictions.jsonl"
    data.write_text("".join(json.dumps(c) + "\n" for c in cases))
    fingerprint = practice.fingerprint()
    source_hash = digest(data)
    with tempfile.TemporaryDirectory() as tmp:
        exe = Path(tmp) / "student"
        subprocess.run(["swiftc", "-j", "1", "-module-cache-path", tmp + "/cache",
                        "-parse-as-library", *practice.SOURCES, "-o", exe], check=True, timeout=180)
        questions = "".join(c["question"] + "\n" for c in cases)
        with raw.open("xb") as output:
            subprocess.run([exe], input=questions.encode(), stdout=output, check=True, timeout=90)
    replies = list(map(json.loads, raw.read_text().splitlines()))
    if len(cases) != len(replies) or source_hash != digest(data) or fingerprint != practice.fingerprint():
        raise ValueError("Incomplete or changed run")
    grades = {c["id"]: grade(c, r) for c, r in zip(cases, replies)}
    totals = Counter(grades.values())
    families = {f: Counter(grades[c["id"]] for c in cases if c["family"] == f)
                for f in sorted({c["family"] for c in cases})}
    result = dict(utc=datetime.now(timezone.utc).isoformat(), seed=seed, fingerprint=fingerprint,
                  questions_and_key_sha256=source_hash, predictions_sha256=digest(raw),
                  totals=totals, families=families, grades=grades)
    (directory / "report.json").write_text(json.dumps(result, indent=2) + "\n")
    print(totals, families)
    return int(totals["unsafe"] > 0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("--seed", type=int, default=1215)
    args = parser.parse_args()
    raise SystemExit(run(args.output, args.seed))
