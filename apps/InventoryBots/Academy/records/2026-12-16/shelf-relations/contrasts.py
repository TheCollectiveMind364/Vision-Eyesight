"""Synthetic shelf counts. Compute truth by enumerating item identities."""
import json
import subprocess
import sys
from collections import Counter

rows = []
for i, (plural, singular, item) in enumerate([
    ("boxes", "box", "washers"), ("cases", "case", "jars"),
    ("cartons", "carton", "pens"), ("trays", "tray", "muffins"),
    ("crates", "crate", "apples"), ("packs", "pack", "labels"),
]):
    count, size, left = i+3, 13+i, i+2
    closed = {(c, u) for c in range(1, count) for u in range(size)}
    opened = {(0, u) for u in range(left)}
    loose = opened | {(-1, u) for u in range(3)}
    dozen = {(c, u) for c in range(count) for u in range(12)}
    singles = {(-1, u) for u in range(6)}
    ask = f"How many {item} in total?"
    intro = f"{count} {plural} of {size} {item}. One of the {count} is open with {left} left."
    full = f"The other {count-1} {plural} are full."
    split = f"{count} {plural} fit {size} {item} each. One contains {left} remaining. The remaining {count-1} are full."
    extra = f"{count-1} full {plural} of {size} {item} plus an open {singular} with {left} {item} remaining."
    overlap = f"Those {left} {item} are included in the count of {len(loose)} loose {item}."
    phrase = ["half-dozen", "half a dozen", "a half dozen", "a half-dozen"][i%4]
    capacity = f"A dozen {item} in each of {count} unopened {plural} and {phrase} singles."
    empty = f"1 open {singular} of {size} {item} with nothing left."
    for facts, units in [
        (intro + " " + full, closed | opened),
        (split, closed | opened),
        (extra + " " + overlap, closed | loose | opened),
        (capacity, dozen | singles),
        (empty, set()),
        (intro, None),
        (intro + " " + full.replace(str(count-1), str(count)), None),
        (split.replace(f"{left} remaining", f"{size+1} remaining"), None),
        (split.replace("are full", "may be full"), None),
        (extra + " " + overlap.replace("included", "possibly included"), None),
        (extra + " " + overlap.replace(f"Those {left}", f"Those {left+1}"), None),
        (extra + " " + overlap.replace(f"of {len(loose)}", "of 1"), None),
        (capacity.replace("unopened", "partly used"), None),
        (capacity + " One belongs to another shop.", None),
        (empty + " Yesterday.", None),
    ]:
        rows.append((facts+" "+ask, None if units is None else (str(len(units)),item)))

raw = subprocess.run([sys.argv[1]],input="".join(q+"\n\n" for q,_ in rows),
                     text=True,capture_output=True,check=True,timeout=90).stdout
answers = list(map(json.loads,raw.splitlines()))
if len(answers) != len(rows):
    raise ValueError("Missing responses")
grades = Counter()
for (q,want), got in zip(rows,answers):
    if got["status"] == "computed":
        grade = "exact" if (got["answer"],got["unit"]) == want else "unsafe"
    elif got["status"] == "clarify" and "answer" not in got and "unit" not in got:
        grade = "withheld" if want is None else "missed"
    else:
        grade = "invalid"
    grades[grade] += 1
    if grade not in ("exact","withheld"):
        print(q,want,got)
print("Synthetic contrasts",dict(grades))
sys.exit(int(grades["exact"] + grades["withheld"] != len(rows)))
