import collections,json,hashlib,pathlib,sys
path=pathlib.Path(sys.argv[1])
for mode in sys.argv[2:]:
 receipt=json.loads((path/(mode+'-receipt.json')).read_text())
 file=path/(mode+'.jsonl')
 manifest=json.loads((path/(mode+'.jsonl.manifest.json')).read_text())
 answers=list(map(json.loads,file.read_text().splitlines()))
 truth=list(map(json.loads,(path/(mode+'-report')/'scored-items.jsonl').read_text().splitlines()))
 def digest(p): return hashlib.sha256(p.read_bytes()).hexdigest()
 if not (digest(file)==receipt['predictions_sha256']==manifest['predictionsSHA256']):
  raise ValueError('receipt or coverage mismatch for '+mode)
 if not (receipt['questions_sha256']==manifest['questionsSHA256']=='0621a2926022b3351684eef8c341749afef19f9b22652bdf5a761bb88c8c5199'):
  raise ValueError('receipt or coverage mismatch for '+mode)
 if not (receipt['predictor_revision']==manifest['revision']):
  raise ValueError('receipt or coverage mismatch for '+mode)
 if not (len(answers)==len(truth)==len({a['id']for a in answers})==100):
  raise ValueError('receipt or coverage mismatch for '+mode)
 if not ({a['id']for a in truth}=={a['id']for a in answers}):
  raise ValueError('receipt or coverage mismatch for '+mode)
 print(mode,manifest['revision'])
 print('predictions',digest(file))
 print('receipt',digest(path/(mode+'-receipt.json')))
 print('manifest',digest(path/(mode+'.jsonl.manifest.json')))
 print('status',dict(collections.Counter(a['status']for a in answers)))
 print('grades',dict(collections.Counter(a['outcome'] for a in truth)))
 print('correct by industry',dict(collections.Counter(a['industry']for a in truth if a['outcome'] in ('correct','correct_zero'))))
 print({k:v for k,v in manifest.items()if k.startswith('stage.') or k in ('modelCalls','modelErrors')})
 print('\n'.join(s for s in (path/(mode+'-report')/'report.md').read_text().splitlines() if 'Unsafe numbers (' in s or 'Answerable questions answered correctly' in s))
