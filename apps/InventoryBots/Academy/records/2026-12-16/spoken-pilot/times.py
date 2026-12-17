"""Only the model request timings. Excludes user, host and startup time."""
from pathlib import Path
import sys,re,statistics
d=Path(sys.argv[1])
times=[float(m) for m in re.findall(r' total time =\s+([.0-9]+) ms', (d/'server.log').read_text())]
for name in ('trial','follow'):
    count=sum('"proposal":' in line for line in (d/(name+'.jsonl')).read_text().splitlines())
    sample,times=times[:count],times[count:]
    if len(sample)!=count or count==0:
        raise ValueError(name)
    print(name,'model server ms',*sample)
    print('calls',count,'median',round(statistics.median(sample)), 'max',round(max(sample)))
print('Other calls outside the two exercises',len(times))
