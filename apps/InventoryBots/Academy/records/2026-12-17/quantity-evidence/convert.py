import json,sys
for line in open(sys.argv[1]):
 i,j,n,u,q=line.rstrip().split('\t')
 print(json.dumps(dict(id=i,industry=j,question=q)))
