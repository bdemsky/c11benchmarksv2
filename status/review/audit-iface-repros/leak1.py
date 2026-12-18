import c11t, os, subprocess, time
from c11t import program as P
S='/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface'
r=P.run_random(S+'/slow',runs=5,seed=3,conflicts=True,lib=S+'/wt',timeout=3, env=dict(os.environ, SLOWN='40000000000'))
print(r, r.error, r.timed_out)
time.sleep(1)
print('procs', subprocess.run(['pgrep','-a','-f',S+'/slow'],capture_output=True,text=True).stdout)
print('tmp', os.listdir('/tmp/claude-1000/aif'))
s=c11t.start(S+'/bug', seed=1, lib=S+'/wt', conflicts=True)
print(s.run_random(50))
s.stop()
time.sleep(1)
print('procs', subprocess.run(['pgrep','-a','-f',S+'/bug'],capture_output=True,text=True).stdout)
for root,d,f in os.walk('/tmp/claude-1000/aif'): print(root, d, f)
