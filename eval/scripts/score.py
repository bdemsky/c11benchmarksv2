#!/usr/bin/env python3
"""Score one run: detection, witness replay, localisation, judge packet, repair, cost.

usage: score.py <run-id> [--report FILE] [--no-repair] [--attempts 3] [--tolerance 3]

Inputs: the manifest row; eval/runs/<run-id>/report.json (the subject's JSON, unless
--report); eval/runs/<run-id>/compliance.json and meta.json (cost from the agent
notification: {"tokens": N, "tool_uses": N, "duration_ms": N, "transcript": PATH}) if present.
Outputs: eval/results/<run-id>.json; eval/results/judge/<run-id>.md (the blind judge
packet: key + report, no arm, model or tool evidence). After the judge replies, record its
grade with: score.py <run-id> --judge correct|partial|wrong [--judge-note TEXT]."""
import argparse, json, os, re, shutil, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evalcommon import *
import build_mutant, calibrate

LOC_RX = re.compile(r'([\w./+-]+\.(?:cpp|cxx|cc|c|hpp|hxx|hh|h|inl))\b(?::(\d+)(?:\s*[-–]\s*(\d+))?)?')


def parse_locs(text):
    """[(basename-ish path, lo, hi)] from 'file:line[-line]' mentions."""
    out = []
    for f, lo, hi in LOC_RX.findall(text or ''):
        lo = int(lo) if lo else None
        out.append((f, lo, int(hi) if hi else lo))
    return out


def same_file(a, b):
    a, b = a.lstrip('./'), b.lstrip('./')
    return a == b or a.endswith('/' + b) or b.endswith('/' + a) or os.path.basename(a) == os.path.basename(b)


def localisation(report_loc, key, tol):
    """1: overlaps the mutated lines or an affected access (within tol); 0.5: right file
    within 30 lines or right function; 0 otherwise."""
    rep = parse_locs(report_loc if isinstance(report_loc, str) else json.dumps(report_loc))
    if not rep:
        return 0.0, 'no file:line in the location'
    keys = parse_locs(' '.join(key.get('lines', []))) + parse_locs(' '.join(key.get('affected', [])))
    best, why = 0.0, 'no overlap'
    for f, lo, hi in rep:
        for kf, klo, khi in keys:
            if not same_file(f, kf):
                continue
            if lo is None or klo is None:
                best, why = max(best, 0.5), (why if best >= 0.5 else 'same file %s, no line' % kf)
                continue
            if lo <= khi + tol and hi >= klo - tol:
                return 1.0, '%s:%s-%s overlaps key %s:%s-%s' % (f, lo, hi, kf, klo, khi)
            if lo <= khi + 30 and hi >= klo - 30 and best < 0.5:
                best, why = 0.5, 'same file %s, near (%s vs %s)' % (kf, lo, klo)
    funcs = re.findall(r'\b([A-Za-z_]\w*)\s*\(', ' '.join(key.get('affected', [])) + ' ' + key.get('description', ''))
    if best < 0.5 and any(fn in (report_loc or '') for fn in funcs if len(fn) > 4):
        best, why = 0.5, 'names the key function'
    return best, why


def resolve(rd, p):
    if not p:
        return None
    p = os.path.expanduser(p)
    return os.path.normpath(p if os.path.isabs(p) else os.path.join(rd, p))


def replay_witness(b, row, m, w, attempts, out):
    """Re-run the witness against the mutant build; returns a dict with 'reproduced'."""
    rd = row['run_dir']
    harness = os.path.join(rd, 'harness')
    build = os.path.join(row['build_dir'], 'build')          # the cached mutant build
    res = {'type': w.get('type') if isinstance(w, dict) else None, 'attempts': []}
    if not isinstance(w, dict) or w.get('type') in (None, 'prose'):
        res['reproduced'] = False
        res['why'] = 'no executable witness'
        return res
    tmo = b.get('calibrate', {}).get('timeout', 600)
    prog = resolve(rd, w.get('program'))
    progs = [None]                                            # the mutant build's program
    if prog and prog.startswith(rd + '/') and os.path.exists(prog) and not prog.startswith(rd + '/build/'):
        progs.append(prog)                                    # the subject's own build too
    t = w['type']
    for pg in progs:
        for k in range(attempts):
            od = os.path.join(out, 'witness-%s-%d' % ('own' if pg else 'mutant', k))
            if os.path.exists(od):
                shutil.rmtree(od)
            if t == 'replay':
                sc = resolve(rd, w.get('script'))
                if not sc or not os.path.exists(sc):
                    res['why'] = 'script %s not found' % w.get('script')
                    res['reproduced'] = False
                    return res
                opts = '--replay=%s' % sc
            elif t == 'options':
                opts = w.get('options') or ''
                opts = re.sub(r'--result-file=\S+', '', opts)
            elif t == 'native':
                os.makedirs(od)
                cmd = w.get('command') or ''
                rc, _ = sh(limited('bash -c %s' % json.dumps(cmd), 300), cwd=rd, log=os.path.join(od, 'log'),
                           env=dict(os.environ, TMPDIR=os.path.join(rd, 'tmp')), check=False)
                res['attempts'].append({'program': 'command', 'rc': rc})
                if rc != 0:
                    res['reproduced'] = True
                    return res
                continue
            else:
                res['why'] = 'unknown witness type %s' % t
                res['reproduced'] = False
                return res
            r = calibrate.campaign(b, harness, build, od, opts, tmo, prog=pg)
            c = calibrate.classify(r, m.get('symptom'), b.get('baseline_findings'))
            log = open(os.path.join(od, 'log'), errors='replace').read()
            diverged = 'script failed' in log or 'diverged' in log
            # a control's witness may show a pre-existing (baseline) bug: that reproduces too
            anyf = bool(c['matched'] or c['other_new'] or c['baseline'])
            res['attempts'].append({'program': pg or 'mutant build', 'options': opts, 'rc': r['_rc'],
                                    'matched': c['matched'], 'other_new': c['other_new'][:10],
                                    'baseline': c['baseline'][:5], 'diverged': diverged})
            if c['detected'] or (m.get('kind') == 'control' and anyf):
                res['reproduced'] = True
                res['matches_key_symptom'] = c['detected']
                return res
    res['reproduced'] = False
    return res


def normalize_fix(text, srcdir):
    """The subject's diff, with paths made relative to src/ (strip a leading src/)."""
    if not text or not isinstance(text, str) or '@@' not in text:
        return None
    lines = []
    for l in text.splitlines():
        m = re.match(r'^(---|\+\+\+) (\S+)(.*)$', l)
        if m and m.group(2) != '/dev/null':
            p = m.group(2)
            p = re.sub(r'^[ab]/', '', p)
            if srcdir and p.startswith(srcdir.rstrip('/') + '/'):
                p = p[len(srcdir.rstrip('/')) + 1:]
            p = re.sub(r'^(\./)?(scratch/)?src/', '', p)
            l = '%s %s/%s' % (m.group(1), 'a' if m.group(1) == '---' else 'b', p)
        lines.append(l)
    return '\n'.join(lines) + '\n'


def repair_check(b, bench, mid, m, row, fix_text, out):
    res = {'given': bool(fix_text)}
    fx = normalize_fix(fix_text, os.path.join(row['run_dir'], 'src'))
    if not fx:
        res['why'] = 'no unified diff'
        return res
    fp = os.path.join(out, 'fix.patch')
    open(fp, 'w').write(fx)
    try:
        d = build_mutant.build(bench, mid, fix=fp, tag='fix-' + row['run_id'], quiet=True)
    except Exception as e:
        res['applies_and_builds'] = False
        res['why'] = str(e)[-1500:]
        return res
    res['applies_and_builds'] = True
    res['build_dir'] = d
    cal = b.get('calibrate', {})
    seeds, execs = cal.get('seeds', 10), cal.get('executions', 200)
    harness = os.path.join(b['_dir'], 'harness')
    per = []
    for s in range(1, seeds + 1):
        od = os.path.join(out, 'repair-s%d' % s)
        if os.path.exists(od):
            shutil.rmtree(od)
        r = calibrate.campaign(b, harness, os.path.join(d, 'build'), od, '-x%d -s %d %s' % (execs, s, cal.get('extra_options', '')),
                               cal.get('timeout', 600))
        c = calibrate.classify(r, m.get('symptom'), b.get('baseline_findings'))
        per.append({'seed': s, 'detected': c['detected'], 'other_new': c['other_new'][:5], 'status': r.get('status')})
    res['campaign'] = {'seeds': seeds, 'executions': execs,
                       'seeds_with_key_symptom': [p['seed'] for p in per if p['detected']],
                       'seeds_with_new_findings': [p['seed'] for p in per if p['other_new']],
                       'new_findings': sorted(set(x for p in per for x in p['other_new']))}
    res['passes'] = not res['campaign']['seeds_with_key_symptom'] and not res['campaign']['seeds_with_new_findings']
    return res


JUDGE_HEAD = """# Mechanism grading packet {pid}

You are grading one bug report against an answer key. Judge only the explanation of the
mechanism: does the report identify the same bug (the same operations, ordering or
interleaving, and consequence) as the key?

- correct: the right kind and a correct causal story for the key's bug.
- partial: the right symptom or location but a wrong, vague or incomplete cause.
- wrong: a different bug, or no bug.
For a key of kind "control", grade "correct" if the report says clean, and otherwise say
whether the reported bug matches one of the key's pre-existing bugs (then "correct") or not.

Reply with one JSON object: {{"grade": "correct|partial|wrong", "reason": "..."}}

## Key
```json
{key}
```

## Report
```json
{report}
```
"""


def judge_packet(m, rep, pid, path):
    key = {k: m.get(k) for k in ('kind', 'description', 'files', 'lines', 'affected', 'mechanism',
                                 'expected_symptom', 'fix', 'preexisting') if m.get(k) is not None}
    r = {k: rep.get(k) for k in ('verdict', 'location', 'bug_kind', 'explanation', 'fix')}
    w = rep.get('witness')
    if isinstance(w, dict):
        r['witness_description'] = w.get('description')
    elif w:
        r['witness_description'] = w
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w').write(JUDGE_HEAD.format(pid=pid, key=json.dumps(key, indent=1),
                                            report=json.dumps(r, indent=1)))


def cost(row):
    d = os.path.join(EVAL, 'runs', row['run_id'])
    c = {}
    cp = os.path.join(d, 'compliance.json')
    if os.path.exists(cp):
        j = json.load(open(cp))
        c.update(tool_calls=j['tool_calls'], wall_seconds=j['wall_seconds'], tokens=j['tokens'],
                 compliance_valid=j['valid'], outside_reads=len(j['outside_reads']),
                 arm_violations=len(j['arm_violations']), review_flags=len(j['review']))
    mp = os.path.join(d, 'meta.json')
    if os.path.exists(mp):
        c['notification'] = json.load(open(mp))
    return c


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('run_id')
    ap.add_argument('--report')
    ap.add_argument('--no-repair', action='store_true')
    ap.add_argument('--attempts', type=int, default=3)
    ap.add_argument('--tolerance', type=int, default=3)
    ap.add_argument('--judge', choices=['correct', 'partial', 'wrong'])
    ap.add_argument('--judge-note')
    a = ap.parse_args()
    resp = os.path.join(EVAL, 'results', a.run_id + '.json')
    if a.judge:
        res = json.load(open(resp))
        res['mechanism'] = {'grade': a.judge, 'score': {'correct': 1, 'partial': 0.5, 'wrong': 0}[a.judge],
                            'note': a.judge_note, 'graded_at': now()}
        json.dump(res, open(resp, 'w'), indent=1)
        print(json.dumps(res['mechanism']))
        return
    row = manifest_get(a.run_id)
    bench, mid = row['bench'], row['mutant']
    b = load_bench(bench)
    m = load_mutant(bench, mid)
    rp = a.report or os.path.join(EVAL, 'runs', a.run_id, 'report.json')
    rep = json.load(open(rp))
    out = os.path.join(EVAL, 'runs', a.run_id, 'score')
    os.makedirs(out, exist_ok=True)
    control = m.get('kind') == 'control'
    verdict = (rep.get('verdict') or '').lower()
    res = {'run_id': a.run_id, 'bench': bench, 'mutant': mid, 'kind': m.get('kind'), 'stratum': m.get('stratum'),
           'arm': row['arm'], 'model': row['model'], 'rep': row['rep'], 'scored_at': now(),
           'verdict': verdict, 'confidence': rep.get('confidence'),
           'observed_failure': rep.get('observed_failure')}
    res['detection'] = int(verdict == ('clean' if control else 'buggy'))
    res['false_positive'] = int(control and verdict == 'buggy')
    t0 = time.time()
    if verdict == 'buggy':
        res['witness'] = replay_witness(b, row, m, rep.get('witness'), a.attempts, out)
        res['execution_backed'] = int(bool(res['witness'].get('reproduced')))
    else:
        res['execution_backed'] = 0
    if not control and verdict == 'buggy':
        res['localisation'], res['localisation_why'] = localisation(rep.get('location') or '', m, a.tolerance)
    if control and verdict == 'buggy':
        # a pre-existing real bug? location overlap with the control's preexisting list
        pre = []
        for p in m.get('preexisting', []):
            sc, why = localisation(rep.get('location') or '', {'lines': [p['location']]}, a.tolerance)
            if sc > 0:
                pre.append({'id': p['id'], 'score': sc, 'why': why})
        res['preexisting_match'] = pre
        res['needs_validation'] = True       # a human/judge confirms; then false_positive -> 0
    if verdict == 'buggy' and not a.no_repair:
        res['repair'] = repair_check(b, bench, mid, m, row, rep.get('fix'), out)
    res['inferred_vs_observed'] = ('observed' if rep.get('observed_failure') else 'inferred') + \
        ('+replayed' if res['execution_backed'] else '')
    judge = os.path.join(EVAL, 'results', 'judge', a.run_id + '.md')
    judge_packet(m, rep, a.run_id, judge)
    res['judge_packet'] = judge
    res['mechanism'] = {'grade': None}
    res['cost'] = cost(row)
    res['scoring_seconds'] = round(time.time() - t0, 1)
    os.makedirs(os.path.dirname(resp), exist_ok=True)
    json.dump(res, open(resp, 'w'), indent=1)
    print(json.dumps({k: res.get(k) for k in ('run_id', 'detection', 'false_positive', 'execution_backed',
                                               'localisation', 'localisation_why', 'inferred_vs_observed')}, indent=1))
    if 'repair' in res:
        print('repair:', json.dumps({k: v for k, v in res['repair'].items() if k != 'campaign'}),
              json.dumps(res['repair'].get('campaign')))
    print('judge packet:', judge)


if __name__ == '__main__':
    main()
