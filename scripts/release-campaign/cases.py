import os,re
from pathlib import Path
B=Path(os.environ['B'])
cases={}
def add(p,x,case='',n=3,**kw):
 name=kw.pop('name',case or Path(x).name)
 if (p,name) in cases: return
 if not x.startswith(('/', 'scripts/','src/')): x=f'src/{p}/build-@/'+x
 cases[p,name]=dict(p=p,name=name,x=x,case=case,n=n,**kw)
def lines(p,f):return (B/'scripts'/p/(f+'.txt')).read_text().split()
for c in lines('v8','tests'):add('v8','src/v8/v8/out/@/v8_unittests_c11',c,1,cwd=True)
for c in lines('arangodb','cases-c11'):add('arangodb','bin/arangodbtests',c,1)
for k in [0,2]:
 for t in 'spawn_work ping_pong_no_work ping_pong_deterministic_work ping_pong_random_work'.split():add('arangodb','bin/arangodb_schedulerperftest',f'ThreadPoolPerfTest/{k}.'+t,1)
for x,cs in [('log-test',lines('yugabyte','logtest-cases')),('mt-log-test',['MultiThreadedLogTest.TestAppends']),('tablet_peer-test',['TabletPeerTest.TestLogAnchorsAndGC','TabletPeerTest.TestActiveOperationPreventsLogGC','TabletPeerTest.TestRollLogAfterTabletPeerShutdown'])]:
 for c in cs:
  tail='release-clang21-dynamic-ninja/tests-'+('tablet/' if x=='tablet_peer-test' else 'consensus/')+x
  add('yugabyte','src/yugabyte__build/'+tail,c,1,native='src/yugabyte/build/'+tail,args=['--num_writer_threads=2','--num_batches_per_thread=5'] if x=='mt-log-test' else [])
for f,x,n in [('dbwbm','db_write_buffer_manager_test',2),('dbwrite','db_write_test',1),('flush','db_flush_test',2),('wbm','write_buffer_manager_test',10)]:
 for c in lines('rocksdb',f+'_cases'):add('rocksdb',x,c,n)
for i in range(1,4):add('rocksdb','inlineskiplist_test','InlineSkipTest.ConcurrentInsert'+str(i),10)
for f,x in [('sb','mooncake-store/tests/storage_backend_test'),('hot_standby_service','mooncake-store/tests/hot_standby_service_test'),('worker_pool_rail_state','mooncake-transfer-engine/tests/worker_pool_rail_state_test'),('multi_transport_batch','mooncake-transfer-engine/tests/multi_transport_batch_test')]:
 for c in lines('mooncake',f+'_cases'):add('mooncake',x,c,3)
for c in lines('grpc','party_cases')+lines('grpc','party_close_cases'):add('grpc','party_mpsc_test',c,2)
add('grpc','memory_quota_stress_test','*MainTest',10)
add('grpc','completion_queue_threading_test','CompletionQueueThreadingTest.MainTest',5)
for c in ['MemoryTrackerParent.ParentAttachedConcurrentlyWithAlloc','ProfileEvents.ChainAccountsPerThreadUserAndGlobal','ProfileEvents.ChainAccountsWithPerCPUDisabled','ProfileEvents.TraceProfileEventPublishedWhileIncrementing','ProfileEvents.ParentAttachedConcurrentlyWithIncrement','PerCPUMemory.ConcurrentAllocFreeAcrossThreadsDoesNotDrift','*']:add('clickhouse','src/clickhouse/build-@/src/c11_unit_tests_common',c,20)
for c in ['MemoryTracker.*','MemoryTrackerLargeAllocationTrace*','OvercommitTracker.*']:add('clickhouse','src/clickhouse/build-@/src/c11_unit_tests_dbms',c,4)
for x,c in re.findall(r'^\| [^|]+ \| ((?:ResourcePoolTest|ObjectPoolTest|ObjectPoolIdleTest|SocketTest|ExecutionQueueTest)\.([a-z_]+))', (B/'status/brpc.md').read_text(), re.M)[:13]:
 add('brpc','test/'+('brpc_socket_unittest' if x.startswith('Socket') else 'bthread_execution_queue_unittest' if x.startswith('Execution') else 'test_butil'),x,10)
for c in re.search('for t in (.*?);',(B/'scripts/duckstation/run_all.sh').read_text()).group(1).split():add('duckstation','bin/common-tests',c,20)
for c in ['ThreadedOutputMatchesInput','ThreadedControlCalls']:add('duckstation','bin/util-tests','CoreAudioStreamTest.'+c,20)
for t in ('alive_thread_pool_test','numas_gguf_fallback_test'):add('fastllm',t,n=5,env=dict(FT_NUMAS='1',FT_THREADS='4'))
for t in (1,2):add('katago','src/katago/cpp/build-c11e/katago',n=1,name='gtp'+str(t),native='src/katago/cpp/build-nate/katago',stdin='boardsize 9\ngenmove b\ngenmove w\nquit\n',args=['gtp','-model',str(B/'src/katago/cpp/tests/models/b1c6nbt.bin.gz'),'-config',str(B/'src/katago/cpp/configs/gtp_example.cfg'),'-override-config',f'numSearchThreads={t},maxVisits=40,logDir=,logToStderr=false,numNNServerThreadsPerModel=1,nnMaxBatchSize=4,ponderingEnabled=false,numEigenThreadsPerModel=1'])
for x,a in [('frame-timing-tests','payload-gate'),('audio-tests','quiesce')]:
 add('lookingglass','scripts/lookingglass/build-@/'+x,args=[a],n=100)
for p,d,targets in [('pcsx2','hbuild-next','mtgs mtvu threadedfilereader'),('shadps4','hbuild','audioout font pthread')]:
 for name in targets.split():add(p,f'scripts/{p}/{d}/{name}/harness',name=name,n=1 if name=='threadedfilereader' else 1000,native='unavailable')
add('blink','src/blink/o/blink/blink',native='src/blink-native/o/blink/blink',n=10,args=[str(B/'scripts/blink/lock_test_small.elf')])
for x in 'thread_pool_empty_tasks thread_pool_lost_wakeup thread_pool_keep_awake lost_wakeup40 lost_wakeup100 lost_wakeup200 lost_wakeup400 lost_wakeup2000 keep_awake_small async_parallel variable_num_threads'.split():
 add('halide','scripts/halide/bin/'+x,n=1 if x.startswith('thread_pool_') or x=='lost_wakeup2000' else 10,native='src/halide/build-native/test/generator/generator_aot_'+x)
for x in ['test_small','test_small_i10']:
 for online in [False,True]:add('tracy','scripts/tracy/'+x+'.@',name=x+('-online' if online else ''),n=3,peer='server' if online else '')
add('tracy','src/tracy/build/capture-@/tracy-capture',n=3,peer='client',args=['-o','cap.tracy','-a','127.0.0.1','-f'])
cb=(B/'scripts/catboost/runs.sh').read_text()
for name,x,a in re.findall(r'^ "([^|]+)\|([^|]+)\|([^"]*)"',cb,re.M):add('catboost',x.replace('$U','util/thread/ut/util-thread-ut'),name=name,n=10,args=a.split())
for q in re.search('for q in (.*?);',cb)[1].split()+['LF_TLockFreeQueue/2/2/8']:
 add('catboost','c11-chunk_queue-bench',name=q,n=10,args=['--benchmark_filter=^BM_'+('' if q.startswith('LF_') else 'CQ_')+q+'/','--benchmark_min_time=1x'])
g=str(B/'deps/gst-c11/c11')
h=str(B/'deps/gst-host')
for a in (B/'scripts/qgc/logs/native-summary.txt').read_text().splitlines():
 s=a.split()[0]
 args=['--unittest:'+s]
 if s.startswith('GstVideoReceiverRecording'):args+=['--unittest-shard:13/24']
 if s.startswith('GstVideoReceiverPipeline'):args+=['--unittest-shard:1/30']
 add('qgc','Debug/QGroundControl',name=s,n=1,args=args,ld=g+'/lib:'+str(B/'deps/glib-c11/c11/lib:')+h+'/lib',natld=h+'/lib',env=dict(QT_QPA_PLATFORM='offscreen',GST_PLUGIN_PATH=g+'/lib/gstreamer-1.0:'+h+'/plugins',GST_PLUGIN_SYSTEM_PATH=g+'/lib/gstreamer-1.0',GST_REGISTRY=g+'/registry.bin',GST_REGISTRY_UPDATE='no'),natenv=dict(QT_QPA_PLATFORM='offscreen',GST_PLUGIN_PATH=h+'/plugins'))
for i in range(1,4):add('rocksdb','inlineskiplist_test','InlineSkipTest.ConcurrentInsertWithHint'+str(i),10)
if os.getenv('REBUILD'):
 for (p,name),t in cases.items():
  if p in ('pcsx2','shadps4'):t.update(x=f'/work/@/{p}/{name}/harness',native=f'/work/native/{p}/{name}/harness',timeout=150)
for (p,name),t in cases.items():
 if p=='halide':
  t.update(env=dict(HL_NUM_THREADS='4'),timeout=125)
  if name.startswith('lost_wakeup') or name=='keep_awake_small':t.update(native='/work/halide-native/'+name)
  if name in ('lost_wakeup100','lost_wakeup200','lost_wakeup400','async_parallel','keep_awake_small','variable_num_threads'):t['n']=1
add('hhvm','/work/hhvm/@','ConcurrentSList.ConcurrentStress',100)
for c in ['AsAtomic8.CompareAndSwap_Concurrent','AsAtomicWord.SetBits_Concurrent']:add('v8','/work/v8-@',c,10)
add('brpc','/work/wsq-@',name='wsq',n=100)
