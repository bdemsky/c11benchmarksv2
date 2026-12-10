#!/usr/bin/env python3
"""Compare C11Tester's TruSt mode (-g) against GenMC.

For each test program, GenMC is run with its optimizations that change the
set of explored executions disabled, and its complete execution graphs are
collapsed into reads-from equivalence classes.  The number of classes must
equal the number of complete executions C11Tester explores, and both tools
must agree on whether the program has a bug (a deadlock c11tester reports
counts as GenMC's when GenMC --check-liveness reports it).

usage: compare.py [-j N] [--timeout S] [--keep] [-v] FILE_OR_DIR...
  a directory is searched recursively for GenMC-style variants/*.c files
  OK*: the counts differ, but ours equals GenMC's with spin-assume and load
  annotation disabled (the tools reduce different loops)
  DEADLK: we report a deadlock where GenMC reports no error but counts
  blocked executions.  GenMC does not report a cycle of threads blocked on
  mutexes (it counts the graph as blocked), so this is expected for a
  program that can deadlock, but check the reported graph by hand
  (lapor/fine-set 3/3 was: an adder at the tail re-locks the head)
"""

import argparse
import concurrent.futures
import os
import re
import signal
import subprocess
import sys
import tempfile

HERE = '/home/bdemsky/mc/benchmarks/wt-fix4-timed/test/trust'
C11 = '/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/fix4t/base'
MC = '/home/bdemsky/mc'
GENMC = os.environ.get('GENMC', os.path.join(MC, 'ref', 'genmc', 'build', 'bin', 'genmc'))
PLUGIN = os.environ.get('CDSPASS_PLUGIN', os.path.join(MC, 'c11tester-llvm', 'build', 'libCDSPass.so'))
CC = os.environ.get('C11TESTER_CC', 'clang-21')
GENMC_FLAGS = ['-rc11', '-disable-mm-detector', '--disable-estimation', '--disable-sr',
               '--disable-ipr', '--disable-bam', '--disable-helper', '--print-exec-graphs']

UNSUPPORTED = re.compile(r'__VERIFIER_(spawn|hp_|plock|atomic_begin|atomic_end|method|nondet|'
                         r'helping|helped|optional|loop_begin|spin_start|spin_end|final|'
                         r'atomic_take|atomic_release|atomic_dec|thread_t|annotate)')

READ_RE = re.compile(r'^\s*\((\d+), (\d+)\): (\S+) .*\[(INIT|BOTTOM|\(\d+, \d+\))\]\s*$')


ACTIVE = set()	# process groups of running commands


def kill_active(signum, frame):
    """Kill every running command's process group, then exit: otherwise a
    harness stopped by timeout(1) or ^C leaves GenMC and C11Tester running."""
    for pgid in list(ACTIVE):
        try:
            os.killpg(pgid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    os._exit(128 + signum)


class Result:
    def __init__(self, returncode, stdout, stderr):
        self.returncode, self.stdout, self.stderr = returncode, stdout, stderr


def run_group(cmd, timeout, env=None, cwd=None):
    """Run cmd in its own process group; on timeout kill the whole group
    (C11Tester forks one process per execution).  None on timeout."""
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                            env=env, cwd=cwd, start_new_session=True)
    ACTIVE.add(proc.pid)
    try:
        out, err = proc.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        os.killpg(proc.pid, signal.SIGKILL)
        proc.communicate()
        return None
    finally:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        ACTIVE.discard(proc.pid)
    return Result(proc.returncode, out, err)


NOSPIN_FLAGS = ['--disable-spin-assume', '--disable-load-annotation']


def genmc_classes(src, timeout, cargs=(), extra=()):
    """Return (classes, blocked, error, msg) for GenMC, or None on failure."""
    p = run_group([GENMC] + GENMC_FLAGS + list(extra) + ['--', '-I', os.path.dirname(src)] +
                  list(cargs) + [src], timeout)
    if p is None:
        return None, 'genmc timeout'
    out = p.stdout + p.stderr
    classes = set()
    cur = []
    skip = False	# inside a graph GenMC reprints for a warning
    prev = ''
    for line in out.splitlines():
        if line.startswith('<-1, 0>'):
            if cur and not skip:
                classes.add(tuple(cur))
            cur = []
            # 'Warning: Unordered writes!' reprints an explored graph after
            # 'Event ... conflicts with event ... in graph:': not a new one
            skip = prev.rstrip().endswith('in graph:')
        if line.strip():
            prev = line
        m = READ_RE.match(line)
        if m:
            cur.append((int(m.group(1)), int(m.group(2)), m.group(4)))
    if cur and not skip:
        classes.add(tuple(cur))
    m = re.search(r'Number of complete executions explored: (\d+)', out)
    complete = int(m.group(1)) if m else 0
    if complete == 0 and not classes:
        classes = set()
    elif not classes:
        classes = {()}	# executions without reads
    m = re.search(r'Number of blocked executions seen: (\d+)', out)
    blocked = int(m.group(1)) if m else 0
    error = 'Error detected' in out
    if p.returncode != 0 and not error:
        return None, 'genmc failed: ' + out[-500:]
    return {'classes': len(classes), 'genmc_complete': complete, 'blocked': blocked,
            'error': error}, out


def c11_run(src, timeout, workdir, cargs=(), extra_env=None):
    exe = os.path.join(workdir, os.path.basename(src) + '.exe')
    cmd = [CC, '-O1', '-g', '-fpass-plugin=' + PLUGIN, '-I', os.path.join(HERE, 'shim'),
           '-include', os.path.join(HERE, 'shim', 'genmc.h'),
           '-I', os.path.dirname(src), '-I', os.path.join(C11, 'include'),
           ] + list(cargs) + [src, '-o', exe, '-L' + C11, '-lmodel', '-lpthread',
           '-Wno-everything']
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0:
        return None, 'compile failed: ' + p.stderr[-800:]
    env = dict(os.environ)
    env['LD_LIBRARY_PATH'] = C11
    env['C11TESTER'] = '-g -v1'
    if extra_env:
        env.update(extra_env)
    p = run_group([exe], timeout, env=env, cwd=workdir)
    if p is None:
        return None, 'c11tester timeout'
    out = p.stdout + p.stderr

    def num(key):
        m = re.search(r'TruSt: ' + key + r' executions: (\d+)', out)
        return int(m.group(1)) if m else None
    complete = num('complete')
    if complete is None and 'C11Tester' not in out:
        # the program never entered the model checker (no threads or
        # atomics): one deterministic execution
        return {'complete': 1 if p.returncode == 0 else 0, 'blocked': 0, 'pruned': 0,
                'buggy': 0 if p.returncode == 0 else 1}, out
    if complete is None:
        return None, 'c11tester crashed (rc=%d): %s' % (p.returncode, out[-800:])
    return {'complete': complete, 'blocked': num('blocked'), 'pruned': num('pruned \\(inconsistent\\)'),
            'buggy': num('buggy'), 'dup': num('DUPLICATE') or 0}, out


def run_one(test, args):
    src, cargs = test
    with tempfile.TemporaryDirectory(dir=args.tmp) as wd:
        g, gout = genmc_classes(src, args.timeout, cargs)
        if g is None:
            return test, 'SKIP', gout, None, None
        c, cout = c11_run(src, args.timeout, wd, cargs)
        if c is None:
            return test, 'FAIL', cout, g, None
        ok = True
        why = []
        if not g['error'] and c['buggy'] > 0 and 'Deadlock detected' in cout:
            # c11tester reports deadlocks (liveness violations); GenMC
            # checks liveness only when asked, which is slower, so ask
            # only here
            p = run_group([GENMC] + GENMC_FLAGS + ['--check-liveness', '--', '-I',
                           os.path.dirname(src)] + list(cargs) + [src], args.timeout)
            if p is not None and 'Liveness violation' in p.stdout + p.stderr:
                g['error'] = True
                g['liveness'] = True
        if (not g['error'] and c['buggy'] > 0 and g['blocked'] > 0 and
                'Deadlock detected' in cout and not c.get('dup')):
            return test, 'DEADLK', cout, g, c
        if g['error'] != (c['buggy'] > 0):
            ok = False
            why.append('bug: genmc=%s c11=%s' % (g['error'], c['buggy'] > 0))
        if c.get('dup'):
            ok = False
            why.append('%d duplicate executions' % c['dup'])
        spin = False
        if not g['error'] and c['buggy'] == 0 and g['classes'] != c['complete']:
            # GenMC's spin-assume and load annotation recognize loops by
            # their shape after its own pipeline; we may block fewer (or
            # other) loop iterations.  Accept GenMC's unreduced count.
            g2, _ = genmc_classes(src, args.timeout, cargs, NOSPIN_FLAGS)
            if ok and g2 is not None and not g2['error'] and g2['classes'] == c['complete']:
                spin = True
            else:
                ok = False
                why.append('complete: genmc rf-classes=%d (no spin-assume: %s) c11=%d' %
                           (g['classes'], g2['classes'] if g2 else '?', c['complete']))
        detail = ''
        if args.verbose and not ok:
            detail = cout[-3000:]
        status = ('OK*' if spin else 'OK') if ok else 'DIFF'
        return test, status, '; '.join(why) + detail, g, c


def collect(paths):
    files = []
    for p in paths:
        if os.path.isdir(p):
            for root, dirs, fs in os.walk(p):
                dirs.sort()
                if os.path.basename(root) == 'variants':
                    for f in sorted(fs):
                        if f.endswith('.c'):
                            files.append(os.path.join(root, f))
        else:
            files.append(p)
    return files


def supported(src):
    text = open(src).read()
    base = os.path.dirname(src)
    for inc in re.findall(r'#include "([^"]+)"', text):
        try:
            text += open(os.path.join(base, inc)).read()
        except OSError:
            pass
    return not UNSUPPORTED.search(text)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('paths', nargs='+')
    ap.add_argument('-j', type=int, default=os.cpu_count())
    ap.add_argument('--timeout', type=int, default=60)
    ap.add_argument('--first-variant', action='store_true', help='only variant 0 of each test')
    ap.add_argument('-v', '--verbose', action='store_true')
    ap.add_argument('--tmp', default=None)
    args = ap.parse_args()
    signal.signal(signal.SIGTERM, kill_active)
    signal.signal(signal.SIGINT, kill_active)
    files = collect(args.paths)
    if args.first_variant:
        files = [f for f in files if re.search(r'0\.c$', f)]
    skipped = [f for f in files if not supported(f)]
    files = [f for f in files if supported(f)]
    tests = []
    for f in files:
        argf = os.path.join(os.path.dirname(os.path.dirname(f)), 'args.rc11.mo.in')
        lines = []
        if os.path.basename(os.path.dirname(f)) == 'variants' and os.path.exists(argf):
            lines = [l.split('|', 1)[1].split() for l in open(argf) if '|' in l]
        if lines:
            for l in lines:
                tests.append((f, tuple(l)))
        else:
            tests.append((f, ()))
    counts = {}
    with concurrent.futures.ThreadPoolExecutor(args.j) as ex:
        for test, status, msg, g, c in ex.map(lambda t: run_one(t, args), tests):
            src = test[0] + ('' if not test[1] else ' ' + ' '.join(test[1]))
            counts[status] = counts.get(status, 0) + 1
            name = os.path.relpath(src, os.path.join(MC, 'ref', 'genmc', 'tests'))
            if status == 'OK':
                print('OK    %s (%d)' % (name, c['complete']))
            elif status == 'OK*':
                print('OK*   %s (%d; = GenMC without spin-assume, %d with)' %
                      (name, c['complete'], g['classes']))
            elif status == 'DEADLK':
                print('DEADLK %s (GenMC: no error, %d blocked; check by hand)' %
                      (name, g['blocked']))
            else:
                print('%-5s %s: %s' % (status, name, msg.strip()[:4000]))
            sys.stdout.flush()
    print('summary:', counts, 'unsupported:', len(skipped))


if __name__ == '__main__':
    main()
