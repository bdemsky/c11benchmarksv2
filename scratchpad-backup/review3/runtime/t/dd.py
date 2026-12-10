import subprocess, sys, os, re
S='/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review3/runtime'
X='r = atomic_exchange_explicit(&x, 0, memory_order_%s);'
prog=[["r = atomic_exchange_explicit(&x, 0, memory_order_release);","atomic_store_explicit(&x, 1, memory_order_seq_cst);","r = atomic_load_explicit(&y, memory_order_seq_cst);"],
["atomic_store_explicit(&y, 2, memory_order_relaxed);","{ int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 1, memory_order_seq_cst, memory_order_seq_cst); r = e; }","r = atomic_fetch_add_explicit(&x, 1, memory_order_release);"],
["atomic_store_explicit(&y, 2, memory_order_seq_cst);","r = atomic_exchange_explicit(&x, 0, memory_order_relaxed);"],
["r = atomic_exchange_explicit(&x, 0, memory_order_seq_cst);"]]
def src(p):
    s='#include <pthread.h>\n#include <stdatomic.h>\natomic_int x, y;\n'
    for t in range(3): s+='void *t%d(void *a){ int r = 0; %s return 0; }\n'%(t,' '.join(p[t]))
    s+='int main(){ pthread_t p[3]; int r = 0;\n pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); %s pthread_join(p[0],0); pthread_join(p[1],0); pthread_join(p[2],0); return 0; }\n'%' '.join(p[3])
    return s
n=0
def test(p):
    global n; n+=1
    f='%s/t/dd/c%d.c'%(S,n); open(f,'w').write(src(p))
    subprocess.run([S+'/cmp.sh', f+'.out', f], env=dict(os.environ,T='60'))
    o=open(f+'.out').read()
    m=re.search(r'DIFF.*?: (.*)',o)
    print(n, 'DIFF '+m.group(1) if m else o.splitlines()[0][-12:], flush=True)
    return bool(m)
assert test(prog)
changed=True
while changed:
    changed=False
    for t in range(4):
        for i in range(len(prog[t])):
            q=[list(l) for l in prog]; del q[t][i]
            if test(q): prog=q; changed=True; break
        if changed: break
print(src(prog))
