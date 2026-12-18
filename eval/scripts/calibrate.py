#!/usr/bin/env python3
"""Plain-fuzz calibration of mutants: K seeds x N executions each.

usage: calibrate.py <bench> <mid>... [--seeds K] [--execs N] [-j 2] [--try-g SEC] [--window SPEC]
                    [--no-write]

For each mutant (built by build_mutant.py; built here if needed) and seed s in 1..K:
  C11TESTER='-x N -s s --result-file=result.json --record-findings=case%d.scr <extra>'
  run through bench.yaml run.cmd, outputs in eval/calib/<bench>/<mid>/<key>/s<s>/.
A seed detects the mutant when a finding matches the mutant yaml's `symptom`
({races: [regex over "site function"], bugs: [regex over bug name]}); findings
matching bench.yaml `baseline_findings` are pre-existing and never count.
Writes `calibration:` and `stratum:` into the mutant yaml (not with --no-write).
--try-g SEC: also one -g run (time-limited); --window SPEC: one --window=SPEC run;
their detections feed the 'hard' stratum."""
import argparse, json, os, re, shutil, sys, time
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evalcommon import *
import build_mutant


def run_cmd(b, harness, build, kind='c11', prog=None):
    prog = prog or b['run']['prog'].format(build=build, kind=kind)
    cmd = b['run']['cmd'].format(harness=harness, build=build, kind=kind, prog=prog)
    env = {k: v.format(harness=harness, build=build, kind=kind) for k, v in b['run'].get('env', {}).items()}
    return cmd, env


def campaign(b, harness, build, outdir, options, timeout, kind='c11', prog=None):
    """One C11Tester run in outdir. Returns the parsed result JSON (or a stub)."""
    os.makedirs(outdir, exist_ok=True)
    cmd, env = run_cmd(b, harness, build, kind, prog)
    tmp = os.path.join(outdir, 'tmp')
    os.makedirs(tmp, exist_ok=True)
    e = dict(os.environ, TMPDIR=tmp, XDG_RUNTIME_DIR=tmp, **env)
    e['C11TESTER'] = options + ' --result-file=result.json'
    t0 = time.time()
    rc, _ = sh(limited(cmd, timeout), cwd=outdir, env=e, log=os.path.join(outdir, 'log'), check=False)
    shutil.rmtree(tmp, ignore_errors=True)
    rp = os.path.join(outdir, 'result.json')
    try:
        r = json.load(open(rp))
    except Exception:
        r = {'status': 'no-result'}
    r['_rc'] = rc
    r['_wall'] = round(time.time() - t0, 2)
    r['_options'] = options
    return r


def findings(r):
    """(race strings, bug names) of a result JSON."""
    races = ['%s %s' % (x.get('site', ''), x.get('function', '')) for x in r.get('races', [])]
    bugs = [x.get('bug', '') for x in r.get('bugs', [])]
    if r.get('status') == 'no-result' or r.get('_rc') in (137, -9):
        bugs.append('run killed or died (rc=%s)' % r.get('_rc'))
    return races, bugs


def classify(r, symptom, baseline):
    """-> dict(detected, first_execution, matched, other) for one result."""
    races, bugs = findings(r)
    base = [re.compile(p) for p in baseline or []]
    isbase = lambda s: any(p.search(s) for p in base)
    rx = [re.compile(p) for p in (symptom or {}).get('races', [])]
    bx = [re.compile(p) for p in (symptom or {}).get('bugs', [])]
    m_r = [s for s in races if not isbase(s) and any(p.search(s) for p in rx)]
    m_b = [s for s in bugs if not isbase(s) and any(p.search(s) for p in bx)]
    first = []
    if m_b:
        first += [x.get('first_execution') for x in r.get('bugs', []) if x.get('bug') in m_b]
    if m_r:
        # the result lists distinct races in order; first_race_execution is the first race's
        # execution, exact only when the first listed race matches
        first.append(r.get('first_race_execution') if races and races[0] in m_r else None)
    first = [f for f in first if f]
    other = [s for s in races + bugs if s not in m_r + m_b and not isbase(s)]
    return {'detected': bool(m_r or m_b), 'first_execution': min(first) if first else None,
            'matched': sorted(set(m_r + m_b)), 'other_new': sorted(set(other)),
            'baseline': sorted(set(s for s in races + bugs if isbase(s)))}


def stratum(rate, targeted, control):
    if control:
        return 'control'
    if rate >= 0.5:
        return 'easy'
    if rate >= 0.05:
        return 'medium'
    return 'hard' if targeted else 'unfound'


def native_stress(b, harness, build, outdir, n, timeout=60):
    """Run the native build n times: count failing exits and timeouts (no C11Tester)."""
    os.makedirs(outdir, exist_ok=True)
    cmd, env = run_cmd(b, harness, build, 'native')
    e = dict(os.environ, TMPDIR=outdir, **env)
    e.pop('C11TESTER', None)
    rcs = {}
    for i in range(n):
        rc, _ = sh(limited(cmd, timeout), cwd=outdir, env=e, log=os.path.join(outdir, 'log'), check=False)
        rcs[rc] = rcs.get(rc, 0) + 1
    return {'runs': n, 'exit_codes': {str(k): v for k, v in rcs.items()},
            'detected': any(k != 0 for k in rcs), 'dir': outdir}


def calibrate(bench, mid, seeds, execs, jobs=2, try_g=None, window=None, write=True, native_runs=0):
    b = load_bench(bench)
    m = load_mutant(bench, mid)
    d = build_mutant.build(bench, mid)
    key = os.path.basename(d)
    build = os.path.join(d, 'build')
    harness = os.path.join(b['_dir'], 'harness')
    cal = b.get('calibrate', {})
    extra = cal.get('extra_options', '')
    tmo = cal.get('timeout', 600)
    root = os.path.join(EVAL, 'calib', bench, mid, key)
    control = m.get('kind') == 'control'

    def one(s):
        out = os.path.join(root, 's%d' % s)
        if os.path.exists(out):
            shutil.rmtree(out)
        r = campaign(b, harness, build, out, '-x%d -s %d --record-findings=case%%d.scr %s' % (execs, s, extra), tmo)
        c = classify(r, m.get('symptom'), b.get('baseline_findings'))
        c.update(seed=s, executions=r.get('executions'), status=r.get('status'), rc=r['_rc'], wall=r['_wall'],
                 race_executions=r.get('race_executions'), buggy=r.get('buggy'), dir=out)
        return c

    t0 = time.time()
    with ThreadPoolExecutor(max_workers=min(jobs, 2)) as ex:
        per = list(ex.map(one, range(1, seeds + 1)))
    hits = [p for p in per if p['detected']]
    rate = len(hits) / float(seeds)
    targeted = {}
    for name, opt in (('g', '-g --time-limit=%d' % try_g if try_g else None),
                      ('window', '--window=%s' % window if window else None)):
        if not opt:
            continue
        out = os.path.join(root, name)
        if os.path.exists(out):
            shutil.rmtree(out)
        r = campaign(b, harness, build, out, opt + ' --record-findings=case%d.scr', tmo + (try_g or 0))
        c = classify(r, m.get('symptom'), b.get('baseline_findings'))
        targeted[name] = {'options': opt, 'detected': c['detected'], 'matched': c['matched'],
                          'status': r.get('status'), 'executions': r.get('executions'), 'dir': out}
    nat = native_stress(b, harness, build, os.path.join(root, 'native'), native_runs) if native_runs else None
    witness_seed = hits[0] if hits else None
    calib = {
        'date': now(), 'tool_commit': tool_lock()['c11tester']['commit'], 'build_key': key,
        'budget': {'seeds': seeds, 'executions': execs, 'extra_options': extra},
        'detection_rate': round(rate, 3),
        'seeds_detected': [p['seed'] for p in hits],
        'first_executions': [p['first_execution'] for p in hits],
        'symptoms_seen': sorted(set(s for p in hits for s in p['matched'])),
        'other_new_findings': sorted(set(s for p in per for s in p['other_new'])),
        'baseline_seen_in_seeds': sum(1 for p in per if p['baseline']),
        'mean_wall_per_seed': round(sum(p['wall'] for p in per) / len(per), 2),
        'targeted': targeted,
        'native_stress': nat,
        'witness_run': witness_seed and {'seed': witness_seed['seed'], 'executions': execs,
                                         'first_execution': witness_seed['first_execution'],
                                         'dir': witness_seed['dir']},
        'wall_seconds': round(time.time() - t0, 1),
    }
    st = stratum(rate, any(t['detected'] for t in targeted.values()), control)
    if write:
        y = load_yaml(m['_yaml'])
        y['calibration'] = calib
        y['stratum'] = st
        dump_yaml(y, m['_yaml'])
    print(json.dumps({'mutant': mid, 'rate': calib['detection_rate'], 'stratum': st,
                      'seeds_detected': calib['seeds_detected'], 'symptoms': calib['symptoms_seen'],
                      'other_new': calib['other_new_findings'][:10]}, indent=1))
    return calib, st


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('bench')
    ap.add_argument('mids', nargs='+')
    ap.add_argument('--seeds', type=int)
    ap.add_argument('--execs', type=int)
    ap.add_argument('-j', type=int, default=2)
    ap.add_argument('--try-g', type=int)
    ap.add_argument('--window')
    ap.add_argument('--no-write', action='store_true')
    ap.add_argument('--native-runs', type=int, default=0, help='also stress the native build N times')
    a = ap.parse_args()
    cal = load_bench(a.bench).get('calibrate', {})
    for mid in a.mids:
        calibrate(a.bench, mid, a.seeds or cal.get('seeds', 10), a.execs or cal.get('executions', 200),
                  a.j, a.try_g, a.window, not a.no_write, a.native_runs)


if __name__ == '__main__':
    main()
