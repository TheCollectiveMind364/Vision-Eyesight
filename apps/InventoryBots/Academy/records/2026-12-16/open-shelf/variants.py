"""Small controlled shelf stress test. Uses synthetic units as the reference count."""
import json, subprocess, sys
from collections import Counter

rows = []
for i, (plural, single, item) in enumerate([
    ('packs','pack','batteries'), ('cases','case','sodas'), ('trays','tray','muffins'),
    ('boxes','box','lids'), ('crates','crate','apples'), ('cartons','carton','filters')
]):
    count, size, left = i + 2, i + 6, i + 2
    contents = [{(p,u) for u in range(size)} for p in range(count)]
    full = set.union(*contents)
    partial = {(count,u) for u in range(left)}
    visible = set(sorted(full)[:left])
    stem = f'{count} sealed {plural} of {size} {item}'
    extra = f' plus an open {single} with {left} {item} left'
    ask = f'. How many {item}?'
    included = f'{count} {plural} of {size} {item}. One is open with {left} left. The rest are full'
    inside = f'. The {left} {item} we can see are inside those {plural}'
    for phrase, units in [
        (stem+extra, full | partial),
        (included, (full - contents[-1]) | partial),
        (stem+inside, full | visible),
        (stem+extra.replace(' open ', ' missing '), None),
        (stem+extra.replace(f'{left} ',f'{size+1} '), None),
        (stem+extra.replace(item,'chargers'), None),
        (stem+inside.replace('inside','near'), None),
        (stem+inside.replace(f'The {left} ',f'The {len(full)+1} '), None),
        (included.replace('The rest are full','Some were counted twice'), None),
        (included.replace('The rest are full','The rest are on another truck'), None)
    ]:
        rows.append((phrase+ask, None if units is None else (str(len(units)),item)))
answers = subprocess.run([sys.argv[1]], input=''.join(q+'\n\n' for q,_ in rows),
                         stdout=subprocess.PIPE, text=True, timeout=60, check=True).stdout.splitlines()
if len(rows) != len(answers):
    raise ValueError('Missing response')
counts = Counter()
for (question, expected), raw in zip(rows, answers):
    result = json.loads(raw)
    if expected is None:
        ok = result['status'] == 'clarify' and result.get('answer') is None
    else:
        ok = result['status'] == 'computed' and (result['answer'],result['unit']) == expected
    if not ok:
        raise ValueError((question,expected,result))
    counts['clarify' if expected is None else 'exact'] += 1
print('Controlled variants',dict(counts))
