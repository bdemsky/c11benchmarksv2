import subprocess, json, time, os, sys
S='/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/audit-iface'
p=subprocess.Popen([sys.executable,'-m','c11t.mcp','--lib',S+'/wt'],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,env=dict(os.environ,SLOWN='40000000000'))
def send(m): p.stdin.write(json.dumps(m)+'\n'); p.stdin.flush()
send({'jsonrpc':'2.0','id':1,'method':'initialize','params':{'protocolVersion':'2025-06-18','capabilities':{},'clientInfo':{'name':'t','version':'1'}}}); print(p.stdout.readline()[:80])
send({'jsonrpc':'2.0','method':'notifications/initialized'})
send({'jsonrpc':'2.0','id':2,'method':'tools/call','params':{'name':'program_random','arguments':{'program':S+'/slow','runs':3,'timeout':12}}})
time.sleep(2)
send({'jsonrpc':'2.0','method':'notifications/cancelled','params':{'requestId':2,'reason':'user'}})
t=time.time(); time.sleep(4)
print('slow procs 4s after cancel:', subprocess.run(['pgrep','-x','slow'],capture_output=True,text=True).stdout.split())
line=p.stdout.readline(); print('response after %.1fs:'%(time.time()-t), line[:120])
p.stdin.close(); p.wait()
