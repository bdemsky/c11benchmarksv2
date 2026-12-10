#!/usr/bin/env python3
# random small atomics programs; outcome = all values read, written to fd 2 by a raw syscall
import random, sys
seed = int(sys.argv[1]); sc = len(sys.argv) > 2 and sys.argv[2] == 'sc'
plain = len(sys.argv) > 2 and sys.argv[2] == 'plain'
R = random.Random(seed)
NV = R.choice([1,1,2]); NT = R.choice([2,2,3])
if sc:
    LO = ['memory_order_seq_cst']; SO = ['memory_order_seq_cst']; RO = ['memory_order_seq_cst']
else:
    LO = ['memory_order_relaxed','memory_order_acquire']
    SO = ['memory_order_relaxed','memory_order_release']
    RO = ['memory_order_relaxed','memory_order_acquire','memory_order_release','memory_order_acq_rel']
out = []
out.append('#include <pthread.h>\n#include <stdatomic.h>\n#include <stdio.h>\n#include <unistd.h>\n#include <sys/syscall.h>\n')
TY = R.choice(['atomic_int','atomic_int','atomic_char','atomic_long'])
PT = {'atomic_int':'int','atomic_char':'char','atomic_long':'long'}[TY]
out.append('struct { %s v[%d]; } g;\n' % (TY, NV))
nres = 0
body = []
val = 1
for t in range(NT):
    ops = []
    for i in range(R.randint(1, 3 if NT == 3 else 4)):
        v = 'g.v[%d]' % R.randrange(NV)
        k = R.choice(['load','load','store','store','fadd','cas','xchg'] + (['pstore'] if plain and i == 0 else []))
        if k == 'load':
            ops.append('res[%d] = atomic_load_explicit(&%s, %s);' % (nres, v, R.choice(LO))); nres += 1
        elif k == 'store':
            ops.append('atomic_store_explicit(&%s, %d, %s);' % (v, val, R.choice(SO))); val += 1
        elif k == 'fadd':
            ops.append('res[%d] = atomic_fetch_add_explicit(&%s, %d, %s);' % (nres, v, 16, R.choice(RO))); nres += 1
        elif k == 'xchg':
            ops.append('res[%d] = atomic_exchange_explicit(&%s, %d, %s);' % (nres, v, val, R.choice(RO))); nres += 1; val += 1
        elif k == 'cas':
            e = R.choice([0, 0, R.randrange(1, max(2,val))])
            so = R.choice(RO); fo = R.choice(LO)
            ops.append('{ %s e = %d; res[%d] = 100 + atomic_compare_exchange_strong_explicit(&%s, &e, %d, %s, %s); res[%d] = e; }' % (PT, e, nres, v, val, so, fo, nres+1)); nres += 2; val += 1
    body.append('void *t%d(void *a){\n  %s\n  return 0; }\n' % (t, '\n  '.join(ops)))
out.append('long res[%d];\n' % (nres + NV))
out += body
main = ['int main(){ pthread_t th[%d];' % NT]
if plain:
    for i in range(NV):
        if R.random() < 0.7: main.append('  *(%s*)&g.v[%d] = %d;' % (PT, i, 0 if R.random() < 0.6 else 64))
for t in range(NT): main.append('  pthread_create(&th[%d],0,t%d,0);' % (t, t))
for t in range(NT): main.append('  pthread_join(th[%d],0);' % t)
for i in range(NV): main.append('  res[%d] = atomic_load_explicit(&g.v[%d], memory_order_relaxed);' % (nres + i, i))
main.append('  char buf[512]; int n = 0; n += snprintf(buf+n, sizeof buf - n, "OUT");')
main.append('  for (int i = 0; i < %d; i++) n += snprintf(buf+n, sizeof buf - n, " %%ld", res[i]);' % (nres + NV))
main.append('  buf[n++] = \'\\n\'; syscall(SYS_write, 2, buf, n);')
main.append('  return 0; }')
out.append('\n'.join(main) + '\n')
sys.stdout.write(''.join(out))
