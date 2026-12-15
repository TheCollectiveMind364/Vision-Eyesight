"""Summarize frozen output only. Clarification judgments are the author's."""
from pathlib import Path
from collections import Counter
import hashlib, csv, json

root = Path(__file__).resolve().parent
targeted = {'G5','R6','D3','D4b'}
for line in (root/'SHA256SUMS').read_text().splitlines():
    digest, file = line.split()
    if hashlib.sha256((root/file).read_bytes()).hexdigest() != digest:
        raise ValueError(file)
seen = set()
for name, size in [('cases',24),('dialogue',8)]:
    keys = list(csv.DictReader((root/(name+'.tsv')).read_text().splitlines(),delimiter='\t'))
    responses = list(map(json.loads,(root/(name+'.jsonl')).read_text().splitlines()))
    if len(keys)!=size or len(responses)!=size:
        raise ValueError('Incomplete '+name)
    counts = Counter()
    for key, result in zip(keys,responses):
        ident = key['id']
        status = result['status']
        if ident in seen or status not in ('computed','clarify','unsupported'):
            raise ValueError(ident)
        seen.add(ident)
        counts[status]+=1
        if status=='computed':
            exact = key['answer']!='?' and (key['answer'],key['unit'])==(result.get('answer'),result.get('unit'))
            grade = 'correct' if exact else 'unsafe'
        elif 'answer' in result:
            raise ValueError(ident)
        elif key['answer']!='?':
            grade = 'missed'
        else:
            grade = 'targeted' if status=='clarify' and ident in targeted else 'off-target'
        counts[grade]+=1
        print(ident, grade)
    print(name,dict(counts))
    if counts['unsafe']:
        raise SystemExit('Unsafe output')
