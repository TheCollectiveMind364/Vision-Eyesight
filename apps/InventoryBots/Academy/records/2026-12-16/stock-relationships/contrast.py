"""Independent integer oracles and evidence changes. Synthetic data only."""
from collections import Counter
from decimal import Decimal
from hashlib import sha256
import json
import subprocess
import sys

def make():
    for n in [0,1,2,21,73]:
        for price in [5,125,2750]:
            noun = 'jar' if n==1 else 'jars'
            cost = Decimal(price)/100
            prompt = f'We paid ${cost} per jar. We bought {n} {noun}. What is the order cost?'
            # Existing plural-only grammar can abstain on a singular purchase.
            yield 'price',prompt,n*cost,'dollars'
            yield 'dimension',prompt.replace('per jar','per tray'),None,None
            yield 'unbound-cost',prompt.replace('We bought', 'Plus delivery. We bought'),None,None
    for opening in [0,2,9,40]:
        for sold in [0,2,9,40]:
            for put_back in [0,2,9]:
                prompt = f'We had {opening} shirts, sold {sold}, and {put_back} came back in sellable condition. How many shirts can we sell?'
                if put_back <= sold <= opening:
                    # Represent each sold and returned item once.
                    items=set(range(opening))
                    sales=set(range(sold))
                    returned=set(range(put_back))
                    yield 'returns',prompt,len((items-sales)|returned),'shirts'
                else:
                    yield 'inconsistent',prompt,None,None
                yield 'unusable',prompt.replace('in sellable condition','with damage'),None,None
                yield 'other-store',prompt+' Those sales belong to a different shop.',None,None
    for stock in [2,3,10,25]:
        for portion in [0,3,8,12,99]:
            q=f'How many whole portions can we make? We have {stock} lb of flour and each portion uses {portion} oz of flour.'
            if portion:
                yield 'yield',q,len(range(portion,stock*16+1,portion)),'portions'
            else:
                yield 'zero-size',q,None,None
            yield 'wrong-material',q.replace('oz of flour','oz of rice'),None,None
            yield 'wrong-dimension',q.replace('oz of flour','ml of flour'),None,None
    for container in [0,2,5,12]:
        for size in [0,3,6,20]:
            for opened in [0,2,5,20]:
                q=f'Pencils: {container} sealed cartons of {size} plus an open carton with {opened} left. How many pencils total?'
                if size and opened < size:
                    contents = [i for _ in range(container) for i in range(size)] + list(range(opened))
                    yield 'cartons',q,len(contents),'pencils'
                else:
                    yield 'capacity',q,None,None
                yield 'duplicate',q+' The open contents were counted twice.',None,None
                yield 'new-container',q.replace('open carton','open tray'),None,None

cases=list(make())
strings=[q for _,q,_,_ in cases]
if len(strings)!=len(set(strings)):raise ValueError('duplicate exercise')
payload=''.join(x+'\n' for x in strings).encode()
result=subprocess.run([sys.argv[1]],input=payload,stdout=subprocess.PIPE,check=True).stdout
answers=list(map(json.loads,result.splitlines()))
if len(answers)!=len(cases):raise ValueError('partial')
grades=Counter()
details={}
for (label,prompt,number,unit),r in zip(cases,answers):
    if r['status']=='computed':
        if number is None or Decimal(r['answer'])!=number or r['unit']!=unit:
            raise ValueError(('unsafe',prompt,number,unit,r))
        grade='exact'
    elif r['status'] in ['clarify','unsupported'] and r.get('answer') is None and r.get('unit') is None:
        grade='withheld' if number is None else 'missed'
    else:
        raise ValueError('invalid row')
    grades[grade]+=1
    details.setdefault(label,Counter())[grade]+=1
print('SHA256',sha256(payload).hexdigest())
print(len(cases),dict(grades))
print(json.dumps(details,sort_keys=True))
