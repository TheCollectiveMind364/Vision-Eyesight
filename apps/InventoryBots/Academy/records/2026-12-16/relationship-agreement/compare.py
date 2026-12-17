"""Compare exact, already-scored released predictions without exporting questions."""
from pathlib import Path
import sys, json, hashlib
if not __debug__:
    raise RuntimeError('Keep validation enabled')
old,new=map(Path,sys.argv[1:])
def read(folder,mode):
    path=folder/(mode+'.jsonl')
    checksum=hashlib.sha256(path.read_bytes()).hexdigest()
    if folder==old:
        assert checksum=={'app':'294e76d285797a9a2f7cb301dd2c283a0cb4d18234892e10707db1087be9f439',
                          'both':'ac67bf8850bcc6fd75116266113f528874bac947f897ecc8cd68b98fae2da29b'}[mode]
    receipt=json.loads((folder/(mode+'-receipt.json')).read_text())
    assert checksum==receipt['predictions_sha256']
    assert receipt['questions_sha256']=='0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199'
    answers=list(map(json.loads,path.read_text().splitlines()))
    records=list(map(json.loads,(folder/(mode+'-report')/'scored-items.jsonl').read_text().splitlines()))
    assert len(answers)==len(records)==len({x['id'] for x in answers})==len({x['id'] for x in records})==100
    assert {x['id'] for x in records}=={x['id'] for x in answers}
    exact={x['id'] for x in records if x['outcome'] in ('correct','correct_zero')}
    numbers={x['id']:(x['answer'],x['unit']) for x in answers if x['status']=='computed'}
    assert numbers.keys()==exact
    return numbers
verified={}
for mode in ('app','both'):
    first,second=read(old,mode),read(new,mode)
    print(mode,'retained',len(first.items()&second.items()),'new',len(second.keys()-first.keys()),
          'lost',len(first.keys()-second.keys()),'changed',sum(first[i]!=second[i] for i in first.keys()&second.keys()))
    verified[mode]=second
print('App answers blocked in combined',len(verified['app'].items()-verified['both'].items()))
print('Combined outside app answers',len(verified['both'].items()-verified['app'].items()))
