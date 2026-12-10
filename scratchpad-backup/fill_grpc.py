import subprocess
B='/home/bdemsky/mc/benchmarks'
p=B+'/status/grpc.md'
s=open(p).read()
summ=subprocess.run(['python3',B+'/scripts/rocksdb/summarize.py']+[B+'/scripts/grpc/logs/'+d+'/summary.txt' for d in ['party400','mq5000','cq2000','party100','partyclose100','mq500']],capture_output=True,text=True).stdout
print(summ)
import re
def get(d):
    l=[x for x in summ.splitlines() if '/'+d+'/' in x][0]
    m=re.search(r': (\d+) cases, (\d+) execs, ([\d.]+) s/exec instr, ([\d.]+) s native',l)
    return m.groups()
pc,pe,pi,pn=get('party400')
res=f'''No model crash, hang or `[BUG]` execution. Totals below: **{int(pe)+5000+2000+900+900+500:,} executions**.

| Campaign (logs) | Cases | Execs | Instr. s/exec | Native s/run | Test failures | Race reports |
|---|---|---|---|---|---|---|
| Mpsc on Parties (`logs/party400`) | {pc} | {int(pe):,} (400 each) | {float(pi):.2f} | {float(pn):.3f} | 0 | 0 |
| same, earlier (`logs/party100` 9 cases, `logs/partyclose100` 9 reduced SeeClose cases) | 18 | 1,800 | 0.72 / 0.59 | 0.047 / 0.033 | 0 | 0 |
| MemoryQuota stress (`logs/mq5000`, `logs/mq500`) | 1 | 5,500 | 0.046 / 0.082 | 0.032 / 0.018 | 0 | 0 |
| CompletionQueue threading (`logs/cq2000`) | 1 | 2,000 | 0.32 | 2.05 (sleep-paced) | 143 execs (G1) | 22 reports in 4 executions, all failing ones (G1) |

Findings:
* **G1 CompletionQueue test failures = early timed-wait expiry (T4).** All 270 failure lines are
  `gpr_event_wait(..., ten_seconds_time())` returning false (completion_queue_threading_test.cc:158,
  167, 189, 195, 258, 273) after ~150 ms of wall time: the model's timed wait expires long before the
  10 s deadline (RocksDB T4, `timedwait3.cc`). After such a failure the test tears down (gtest
  `TestPartResult` strings, `gpr_event`s on the stack, epoll set) while producer/consumer threads still
  run; the 22 race reports (sync.cc:73/78 `gpr_event_wait`, posix/thd.cc:145, ev_epoll1_linux.cc:133
  /1206, gtest/libstdc++ destructors) occur only in 4 executions, all of them failing ones. Not program
  bugs. Repro: `scripts/grpc/run.sh c11 completion_queue_threading_test CompletionQueueThreadingTest.MainTest 200 1800`.
* Mpsc (`mpsc.cc`) and MemoryQuota (`memory_quota.cc`): nothing reported.'''
rem='''* channelz (`channelz.cc`, top-2): needs an option (b) harness (the project's tests are single-threaded).
* `lockfree_event.cc` (§3.3): not tried (POSIX poller tests).
* CQ test is limited by T4 (7% of executions fail early); rerun when timed waits honour deadlines.
* `server_callback.h` (§3.3): only exercised by end-to-end C++ tests (servers, sockets); not attempted.'''
s=s.replace('RESULTS',res,1).replace('REMAINS',rem).replace('CompletionQueue test: CQ_STATUS. No findings so far.','CompletionQueue test also runs. No program findings (the CQ test fails only through T4).')
s=s.replace('* Disk: 5.9 GB (before the CQ c11 build).','* Disk: 7.7 GB.')
open(p,'w').write(s)
