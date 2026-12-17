"""Make sure scoring can't silently pass a role swap, missing row or wrong unit."""
import contextlib, io, json, sys, tempfile
from pathlib import Path
from grade import score

def check(record, artifacts):
    def read(file):
        return [json.loads(r) for r in file.read_text().splitlines()]
    with tempfile.TemporaryDirectory() as tmp, contextlib.redirect_stdout(io.StringIO()):
        out = Path(tmp)
        (out/'trial-app.jsonl').write_bytes((artifacts/'trial-app.jsonl').read_bytes())
        def run(rows, valid=False):
            (out/'trial.jsonl').write_text(''.join(json.dumps(r)+'\n' for r in rows))
            try:
                score(record,out,'trial')
            except ValueError:
                if valid:
                    raise
                return
            if not valid:
                raise RuntimeError('Defective predictions passed')
        def data():
            return read(artifacts/'trial.jsonl')
        run(data(),True)
        run(data()[1:])
        i=next(j for j,r in enumerate(data()) if 'review' in r)
        for k,v in [('simulatedAnswer','1000012'),('simulatedUnit','units')]:
            rows=data()
            rows[i][k]=v
            run(rows)
        rows=data()
        rows[i]['proposal']['roles'][-1]='unknown'
        run(rows)
        rows=data()
        rows[-1]=rows[i]
        run(rows)
        rows=data()
        del rows[i]['review']
        run(rows)
    print('Six scoring corruptions rejected')

if __name__=='__main__':
    check(Path(sys.argv[1]),Path(sys.argv[2]))
