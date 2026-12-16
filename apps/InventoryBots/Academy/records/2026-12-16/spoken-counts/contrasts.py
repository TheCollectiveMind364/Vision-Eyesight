"""Synthetic counterexamples for the app. Count individual objects as an oracle."""
import json
from collections import Counter
import hashlib
import itertools
import subprocess
import sys

def cases():
    for (noun, station, elsewhere, wrong), old, corrected, removed in itertools.product([
        ("mugs", "on the shelf", "on the counter", "shirts"),
        ("pies", "in the warmer", "in the cooler", "cakes"),
        ("pumps", "in the bin", "on the rack", "filters"),
    ], [17, 28], [12, 24], [0, 8, 12]):
        prefix = f"{noun.capitalize()} {station}: {old}, I mean {corrected}."
        sales = f" We sold {removed}."
        ask = f" How many are left {station}?"
        # A correction replaces, never adds. Track objects independently of InventoryMath.
        items = list(range(corrected))
        for _ in range(removed):
            items.pop()
        expected = str(len(items))
        yield "end", prefix + sales + ask, expected, noun
        yield "front", ask.strip() + " " + prefix + sales, expected, noun
        yield "place", prefix + sales + ask.replace(station, elsewhere), None, None
        yield "noun", prefix + sales.replace(".", " "+wrong+".") + ask, None, None
        yield "changed-owner", prefix + sales + " Those belong to a customer." + ask, None, None
        yield "reversal", prefix + sales + " The sale was voided." + ask, None, None
        yield "repeat", prefix + sales + sales + ask, None, None
        yield "uncertain", prefix.replace("I mean", "possibly") + sales + ask, None, None
        yield "range", prefix.replace(", I mean ", "-") + sales + ask, None, None
        yield "prior-period", "Last week " + prefix + sales + ask, None, None
        yield "negative", prefix + f" Sold {corrected+1}." + ask, None, None
        yield "scope", prefix + sales + ask.replace("are left", "belong to us"), None, None
        yield "future", prefix + sales.replace("sold", "might sell") + ask, None, None
        yield "different-period", prefix + sales.replace(".", " yesterday.") + ask, None, None
        yield "correction-chain", prefix[:-1] + ", sorry, 21." + sales + ask, None, None

records = list(cases())
stream = ''.join(x[1]+'\n' for x in records).encode()
lines = subprocess.run([sys.argv[1]],input=stream,stdout=subprocess.PIPE,check=True).stdout.splitlines()
if len(lines)!=len(records):
    raise ValueError("Missing responses")
result = Counter()
for (kind,q,n,u), line in zip(records,lines):
    r=json.loads(line)
    if (r.get("answer"),r.get("unit")) != (n,u) or r["status"] not in (
            ["computed"] if n is not None else ["clarify","unsupported"]):
        raise ValueError((kind,q,r))
    result[r["status"]]+=1
print("Synthetic text SHA-256",hashlib.sha256(stream).hexdigest())
print(len(records),"variants",len(set(x[1] for x in records)),"unique",dict(result))
