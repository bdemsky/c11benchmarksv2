from peer import companion
from cases import *
import sys,json,time,tempfile,subprocess,concurrent.futures,hashlib,functools,random
out=Path('/work')/sys.argv[1];out.mkdir(exist_ok=True)
lib=B/'wt-codexfix/release'
@functools.lru_cache(None)
def deps(exe,path):
 return subprocess.run(['ldd',exe],env=dict(os.environ,LD_LIBRARY_PATH=path),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=30).stdout
def run(t,m,s):
 name,p=t['name'],t['p']
 key=p+'-'+re.sub('[^a-zA-Z0-9_.-]','_',name)[:75]+'-'+hashlib.sha1(name.encode()).hexdigest()[:6]+f'-{m}-{s}'
 dst=out/(key+'.json')
 if dst.exists():return json.loads(dst.read_text())
 nat=m=='native'
 exe=str(B/(t.get('native',t['x']) if nat else t['x']).replace('@','native' if nat else 'c11'))
 path=str(lib if m!='base' else B/'lib-next') if not nat else ''
 path=':'.join(filter(None,[path,t.get('natld' if nat else 'ld')]))
 cmd=[exe]+(['--gtest_filter='+t['case']] if t['case'] else [])+t.get('args',[])
 n=1 if nat else t['n']
 opts=f"-x{n} --seed={s} -v1 "+t.get('opts','')
 row=dict(**t,arm=m,mode=m,seed=s,cmd=cmd,opts='' if nat else opts,want=n)
 def save(reason):
  row['status']=reason
  temp=dst.with_suffix('.tmp');temp.write_text(json.dumps(row));temp.replace(dst)
  print(p,name[:28],m,s,reason,row.get('executions'),row.get('elapsed'),flush=True)
  return row
 if m=="mc": opts="-g -M cpp20 --time-limit=120";row.update(opts=opts,want=None)
 if not Path(exe).exists():return save('missing')
 ld=deps(exe,path)
 row['ld']=[l.strip() for l in ld.splitlines() if 'libmodel' in l or 'not found' in l]
 if 'not found' in ld:return save('dependencies')
 if not nat and not (os.getenv("BOUND") == m and str(B/"lib-next/libmodel.so") in ld) and path.split(':')[0]+'/libmodel.so' not in ld:return save('linkage')
 if nat and 'libmodel.so' in ld:return save('native-linkage')
 with tempfile.TemporaryDirectory(dir='/tmp') as tmp:
  report=Path(tmp)/'r.json'
  env=dict(os.environ,LD_LIBRARY_PATH=path,HOME=tmp,TMPDIR=tmp,TEST_TMPDIR=tmp,YB_TEST_TMPDIR=tmp,XDG_RUNTIME_DIR=tmp)
  env.update(t.get('natenv' if nat and 'natenv' in t else 'env',{}))
  if not nat:env['C11TESTER']=opts+(' --result-file='+str(report) if m!='base' else '')
  log=out/(key+'.log')
  with companion(B,t.get('peer'),tmp), log.open('wb') as fp:
   start=time.monotonic()
   j=subprocess.run(['timeout','-s','KILL',str(t.get('timeout',90) if not nat else 35)]+(["setarch","-R"] if p=="catboost" else [])+cmd,env=env,cwd=str(Path(exe).parent) if t.get('cwd') else tmp,input=t.get('stdin','').encode(),stdout=fp,stderr=subprocess.STDOUT)
   row.update(rc=j.returncode,elapsed=round(time.monotonic()-start,5))
  with log.open('rb') as fp:
   raw=fp.read(4000000)
   if log.stat().st_size>4000000:fp.seek(-400000,2);raw+=fp.read()
  text=raw.decode(errors='replace')
  row.update(passed=len(re.findall(r'\[  PASSED  \]',text)),failed=text.count('[  FAILED  ]'),races=text.count('Data race'),zero='Running 0 tests' in text)
  if report.exists():row.update(json.loads(report.read_text()))
  if m=='base':
   for a,b in [('executions','Total executions'),('buggy','Number of buggy executions'),('complete','Number of complete, bug-free executions')]:
    hits=re.findall(b+r': (\d+)',text)
    if hits:row[a]=int(hits[-1])
  if row['zero']:return save('zero-tests')
  if j.returncode in (-9,137,124):return save('killed')
  if m=="mc":return save(row.get("status","no-result"))
  if nat:return save('native-error' if j.returncode else 'native-ok')
  if row.get('executions')!=n:return save('short' if 'executions' in row else 'no-result')
  if row.get('too_long'):return save('truncated')
  return save(row.get('status','complete'))
start_seed=int(os.environ.get('FIRST_SEED',101))
def job(t):
 for m in sys.argv[2].split(','):
  for s in range(start_seed,start_seed+(1 if m=='native' else int(sys.argv[3]))):
   try:r=run(t,m,s)
   except Exception as e:raise RuntimeError((t["name"],m,s)) from e
   if r['status'] in ('missing','zero-tests','dependencies','linkage','killed','short','no-result'):break
ts=[t for t in cases.values() if re.search(sys.argv[5],t['p']+'/'+t['name'])]
if os.environ.get('SAMPLE'):
 selection=json.loads(Path(__file__).with_name('sample.json').read_text())
 ts=[dict(t,n=min(25,t['n'])) for t in ts if selection[t['p']]==t['name']]
 assert len(ts)==len(selection)
random.Random(start_seed).shuffle(ts)
with concurrent.futures.ThreadPoolExecutor(int(sys.argv[4])) as pool:list(pool.map(job,ts))
