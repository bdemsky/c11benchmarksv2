import c11t, os, signal, time, subprocess, glob
S='/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface'
before=set(glob.glob('/tmp/c11tester-session-*'))
s=c11t.start(S+'/slow', seed=1, lib=S+'/wt', env=dict(os.environ, SLOWN='3000000'))
print('hello', {k:s.hello.get(k) for k in ('pid','server_pid','dir')})
r=s.cmd('async random 100000'); print(r)
time.sleep(2)
pg=s.meta['pgid']
print('procs before', subprocess.run(['pgrep','-g',str(pg)],capture_output=True,text=True).stdout.split())
os.kill(s.hello['pid'], signal.SIGKILL)
time.sleep(3)
print('procs after', subprocess.run(['pgrep','-g',str(pg)],capture_output=True,text=True).stdout.split())
print('new dirs', set(glob.glob('/tmp/c11tester-session-*'))-before)
print('sessions', c11t.sessions())
for root,d,f in os.walk('/tmp/claude-1000/aif/c11t'): print(root,d,f)
print('server alive?', os.path.exists('/proc/%d' % s.hello['server_pid']), open('/proc/%d/stat' % s.hello['server_pid']).read().split()[2] if os.path.exists('/proc/%d' % s.hello['server_pid']) else '')
print('all slow procs', subprocess.run(['pgrep','-a','-x','slow'],capture_output=True,text=True).stdout)
