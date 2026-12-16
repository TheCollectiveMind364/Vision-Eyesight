from pathlib import Path
import json
for name in ["examples.tsv","transfer.tsv"]:
    for line in Path(__file__).with_name(name).read_text().splitlines():
        uid,industry,_,_,question=line.split("\t")
        print(json.dumps(dict(id=uid,industry=industry,question=question),ensure_ascii=False))
