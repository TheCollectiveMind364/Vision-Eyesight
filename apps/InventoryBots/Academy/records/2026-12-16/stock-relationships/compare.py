"""Aggregate released regression changes without exporting evaluator text or IDs."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re, sys, json

source, previous, final = map(Path,sys.argv[1:])
if sha256(source.read_bytes()).hexdigest() != "0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199":
    raise ValueError("Wrong question file")

def rows(p):
    result = list(map(json.loads,p.read_bytes().splitlines()))
    if len(result)!=100 or len(set(r['id'] for r in result))!=100:
        raise ValueError("Incomplete")
    return {r['id']:r for r in result}

questions=rows(source)
# First signal wins. These are rough triage buckets, not labels from the key.
signals = [
 ('measure',r'\b(?:kilograms?|kgs?|g|grams?|lb|lbs|pounds?|oz|ounces?|gallons?|quarts?|ml|liters?|l)\b'),
 ('price or rate',r'%|percent|\$|cost|price'),
 ('ownership or status',r'own|ours|vendor|consign|customer|supplier|transit|another|belong|reserv|allocat|held|hold|includ|already|inside|pick|ship|returned'),
 ('containers',r'\b(?:cases?|crates?|pack(?:s)?|boxes|cartons?|trays?|pallets?|dozen|sleeves?|box|bags?)\b'),
 ('movement',r'sold|serv|left|start|opening|received|have|had|stock')
]
def group(s):
    return next((name for name,rx in signals if re.search(rx,s.lower())),'other')

def outcomes(path,mode):
    preds=rows(path/(mode+'.jsonl'))
    grades=rows(path/(mode+'-report')/'scored-items.jsonl')
    if questions.keys()!=preds.keys() or questions.keys()!=grades.keys():
        raise ValueError('Coverage changed')
    if any(r['status']=='computed' and grades[i]['outcome'] not in ('correct','correct_zero') for i,r in preds.items()):
        raise ValueError('Unsafe number')
    return {i:(r['answer'],r['unit']) for i,r in preds.items() if r['status']=='computed'},grades

answers={}
for mode in ('app','both'):
    before,old = outcomes(previous,mode)
    after,_ = outcomes(final,mode)
    answers[mode]=after
    print(mode,'retained',len(before.items() & after.items()),'new',len(after.keys()-before.keys()),'lost',len(before.keys()-after.keys()))
    missed={i:group(questions[i]['question']) for i,row in old.items() if row['outcome']=='missed_solvable'}
    if len(missed)!=76:raise ValueError('Unexpected baseline')
    print('prior misses',dict(Counter(missed.values())))
    print('recovered',dict(Counter(v for i,v in missed.items() if i in after)))
app,both=answers['app'],answers['both']
if not both.items() <= app.items():raise ValueError('Combined answer differs')
print('app exact blocked by combined',len(app)-len(both))
