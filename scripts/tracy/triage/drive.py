# gdb driver: follow every forked execution child; stop at the first SIGABRT/SIGSEGV
import gdb
gdb.execute("set pagination off")
gdb.execute("set confirm off")
gdb.execute("set follow-fork-mode child")
gdb.execute("set detach-on-fork off")
gdb.execute("set schedule-multiple off")
gdb.execute("set print inferior-events off")
gdb.execute("set print thread-events off")
gdb.execute("handle SIGPIPE nostop noprint pass")
gdb.execute("handle SIGABRT stop print")
gdb.execute("handle SIGSEGV stop print")
gdb.execute("handle SIGUSR1 nostop noprint pass")
gdb.execute("handle SIGCHLD nostop noprint pass")
stopsig = [None]
def on_stop(ev):
    if isinstance(ev, gdb.SignalEvent):
        stopsig[0] = ev.stop_signal
gdb.events.stop.connect(on_stop)
gdb.execute("run")
n = 0
while True:
    infs = [i for i in gdb.inferiors() if i.pid != 0]
    if stopsig[0] in ("SIGABRT", "SIGSEGV"):
        print("=== CRASH after %d children: %s" % (n, stopsig[0]))
        break
    # remove dead inferiors, resume the parent (lowest num live)
    for i in gdb.inferiors():
        if i.pid == 0 and i.num != 1:
            try: gdb.execute("remove-inferiors %d" % i.num)
            except gdb.error: pass
    live = [i for i in gdb.inferiors() if i.pid != 0]
    if not live:
        print("=== all exited after %d children" % n); break
    # prefer the newest child; else the parent
    tgt = max(live, key=lambda i: i.num)
    gdb.execute("inferior %d" % tgt.num, to_string=True)
    if tgt.num == min(i.num for i in live) and len(live) == 1: pass
    n += 1
    stopsig[0] = None
    try:
        gdb.execute("continue")
    except gdb.error as e:
        print("cont error", e)
