import re,sys
def load(p):
    d={}
    for l in open(p):
        m=re.match(r'^(OK\*?|FAIL|SKIP|DIFF|ERROR)\s+(\S+?):?\s(.*)$', l.rstrip())
        if m: d[m.group(2).rstrip(':')]=(m.group(1), m.group(3).strip())
    return d
a=load(sys.argv[1]); b=load(sys.argv[2])
for k in sorted(set(a)|set(b)):
    if a.get(k)!=b.get(k): print(k, '\n  base:', a.get(k), '\n  mine:', b.get(k))
