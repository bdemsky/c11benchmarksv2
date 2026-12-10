import re,sys
def gm(path):
    txt=open(path).read(); res=set(); cur=None; tid=None
    for line in txt.splitlines():
        if line.startswith('<-1, 0>'):
            if cur is not None: res.add(fin(cur))
            cur={'ev':{}, 'rf':{}}; tid=0; continue
        if line.startswith('Warning') or line.startswith('***') or line.startswith('Coherence'):
            if cur is not None: res.add(fin(cur)); cur=None
            continue
        m=re.match(r'<\d+, (\d+)>',line)
        if m and cur is not None: tid=int(m.group(1)); continue
        m=re.match(r'\s*\((\d+), (\d+)\): (\w+) \(([^,]*), (-?\d+)\)( \[(INIT|\(\d+, \d+\))\])?',line)
        if m and cur is not None:
            t,i,k=int(m.group(1)),int(m.group(2)),m.group(3)
            if k.startswith('THREAD'): continue
            n=len([1 for (tt,ii) in cur['ev'] if tt==t])
            cur['ev'][(t,i)]=(t,n)
            if m.group(7): cur['rf'][(t,i)]=m.group(7)
    return res
def fin(cur):
    out=[]
    for (t,i),src in cur['rf'].items():
        if src=='INIT': s='I'
        else:
            a,b=map(int,src.strip('()').split(', ')); s=cur['ev'].get((a,b),('?',a,b))
        out.append((cur['ev'][(t,i)],s))
    return tuple(sorted(out,key=str))
def c11(path, tmap):
    res=set(); cur=None
    for line in open(path).read().splitlines():
        if line.startswith('TruSt graph'):
            if cur: res.add(fin2(cur,tmap))
            cur=[]; continue
        m=re.match(r'\s+#(\d+) T(\d+)\.(-?\d+) (\w+) loc=\S+( rf=#(\d+))?',line)
        if m and cur is not None: cur.append((int(m.group(1)),int(m.group(2)),int(m.group(3)),m.group(4),m.group(6)))
        elif cur is not None and cur and not line.startswith('  '):
            res.add(fin2(cur,tmap)); cur=None
    if cur: res.add(fin2(cur,tmap))
    return res
def fin2(cur,tmap):
    ev={}; 
    for (s,t,i,k,rf) in sorted(cur,key=lambda x:(x[1],x[2])):
        if t==0: ev[s]='I'; continue
        n=len([1 for v in ev.values() if v!='I' and v[0]==tmap[t]])
        ev[s]=(tmap[t],n)
    out=[(ev[s],ev.get(int(rf),'?')) for (s,t,i,k,rf) in cur if rf]
    return tuple(sorted(out,key=str))
tmap=eval(sys.argv[3])
G=gm(sys.argv[1]); C=c11(sys.argv[2],tmap)
print(len(G),len(C))
for x in G-C: print('only genmc',x)
for x in C-G: print('only c11',x)
