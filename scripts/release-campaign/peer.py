import subprocess,os,signal,time,contextlib
@contextlib.contextmanager
def companion(b,kind,tmp):
 if not kind:
  yield
  return
 args=[str(b/'scripts/tracy/test_small_i10.native')] if kind=='client' else [str(b/'src/tracy/build/capture-native/tracy-capture'),'-o','peer.tracy','-a','127.0.0.1','-f']
 peer=subprocess.Popen(['bash','-c','while true; do "$@" || sleep 0.1; done','peer']+args,cwd=tmp,stdout=subprocess.DEVNULL,stderr=subprocess.STDOUT,start_new_session=True)
 try:
  time.sleep(.3)
  yield
 finally:
  os.killpg(peer.pid,signal.SIGKILL)
  peer.wait()
