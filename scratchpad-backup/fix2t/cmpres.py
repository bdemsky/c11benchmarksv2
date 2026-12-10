import re,sys
def load(p):
    d={}
    for l in open(p):
        m=re.match(r'^(OK\*?|DIFF|FAIL|SKIP|ERR\w*)\s+(correct/\S+(?: -\S+)*)(.*)$', l.rstrip())
        if not m: continue
        st,name,rest=m.groups()
        name=name.rstrip(':')
        # normalise
        res=st
        if st.startswith('OK'): res=st+rest.strip()
        elif 'timeout' in rest: res=st+' timeout'
        elif 'compile failed' in rest: res=st+' compile'
        elif 'genmc' in rest and st=='SKIP': res='SKIP'
        else: res=st+' '+rest.strip()[:120]
        d[name]=res
    return d
a=load(sys.argv[1]); b=load(sys.argv[2])
print(len(a),len(b))
for k in sorted(set(a)|set(b)):
    if a.get(k)!=b.get(k):
        print(k, '\n   base:', b.get(k), '\n   new: ', a.get(k))
