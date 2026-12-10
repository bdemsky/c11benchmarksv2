import re,sys
from collections import Counter
def genmc(text):
    ex=[];cur=None
    for line in text.splitlines():
        m=re.match(r'<(-?\d+), (\d+)>',line)
        if m and m.group(2)=='0' and m.group(1)=='-1':
            if cur is not None: ex.append(frozenset(cur))
            cur=set(); continue
        m=re.match(r'\s*\((\d+), (\d+)\): (\S+) \(([^,]*), (-?\d+)\) \[(INIT|BOTTOM|\((\d+), (\d+)\))\]',line)
        if m and cur is not None:
            t=int(m.group(1)); k=sum(1 for (a,b,c) in cur if a==t)
            cur.add((t, k, 'I' if m.group(6)=='INIT' else int(m.group(7))))
    if cur is not None: ex.append(frozenset(cur))
    return ex
def c11(text):
    ex=[];cur=None;ev={}
    def fin():
        if cur is None: return
        s=set(); cnt=Counter()
        for n,(t,i,k,l,rf) in sorted(ev.items(), key=lambda kv:(kv[1][0],kv[1][1])):
            if k in ('R','Rx') and rf in ev and not l.startswith('00007'):
                wt=ev[rf][0]
                s.add((t-1, cnt[t], 'I' if wt==0 else wt-1)); cnt[t]+=1
        ex.append(frozenset(s))
    for line in text.splitlines():
        if line.startswith('TruSt graph'):
            fin(); cur=1; ev={}; continue
        m=re.match(r'\s+#(\d+) T(\d+)\.(-?\d+) (\S+) loc=(\S+)(?: rf=#(\d+))?',line)
        if m and cur:
            ev[int(m.group(1))]=(int(m.group(2)),int(m.group(3)),m.group(4),m.group(5),int(m.group(6)) if m.group(6) else None)
    fin(); return ex
g=genmc(open(sys.argv[1]).read()); c=c11(open(sys.argv[2]).read())
gs=set(g); cs=Counter(c)
print('genmc graphs',len(g),'classes',len(gs),'c11 graphs',len(c),'classes',len(cs))
for e in cs:
    if e not in gs: print('only c11:',sorted(e))
for e in gs:
    if e not in cs: print('only genmc:',sorted(e))
for e,k in cs.items():
    if k>1: print('dup c11 x%d'%k,sorted(e))
