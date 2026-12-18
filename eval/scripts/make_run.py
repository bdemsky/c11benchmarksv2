#!/usr/bin/env python3
"""Generate one subject run dir plus its prompt.

usage: make_run.py <bench> <mid> <arm> <model> <rep> [--minutes 60] [--a1-seeds K --a1-execs N]

Creates $EVAL_RUNROOT (default /home/bdemsky/mc/eval-runs)/<run-id>/ with
  src/ (patched, no .git, uniform mtimes), build/ (hard links of the cached build; A0: native
  only), harness/, tool/ (not A0), README.md, scratch/, tmp/, campaign/ (A1), PROMPT.md;
appends a row to eval/runs/manifest.jsonl, makes eval/runs/<run-id>/ for the report and
prints the prompt's path."""
import argparse, json, os, re, shutil, subprocess, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evalcommon import *
import build_mutant, calibrate


def strip_blocks(text, tag, keep):
    """<!--tag-->...<!--/tag--> blocks: keep their content or drop them."""
    pat = re.compile(r'<!--%s-->(.*?)<!--/%s-->' % (tag, tag), re.S)
    return pat.sub(lambda m: m.group(1) if keep else '', text)


def make_readme(b, arm, rd):
    parts = [open(os.path.join(b['_dir'], 'README.subject.md')).read()]
    h = os.path.join(b['_dir'], 'README.howto.md')
    if os.path.exists(h):
        t = open(h).read()
        t = strip_blocks(t, 'c11', arm != 'A0')
        t = strip_blocks(t, 'campaign', arm == 'A1')
        parts.append(t.replace('{{RUN_DIR}}', rd))
    return '\n'.join(parts)


def normalize_mtimes(root, stamp):
    """All files the same mtime, so the mutated file does not stand out."""
    subprocess.run(['find', root, '-exec', 'touch', '-h', '-d', '@%d' % stamp, '{}', '+'], check=True)


def run_campaign(b, rd, seeds, execs):
    """A1: the fixed fuzz campaign, run inside the run dir on its own build."""
    cdir = os.path.join(rd, 'campaign')
    os.makedirs(cdir)
    harness = os.path.join(rd, 'harness')
    build = os.path.join(rd, 'build')
    tmo = b.get('calibrate', {}).get('timeout', 600)
    extra = b.get('calibrate', {}).get('extra_options', '')
    cmd, env = calibrate.run_cmd(b, harness, build)
    lines = ['# The fuzz campaign', '',
             'Each seed directory was produced by one run of this command in that directory:', '',
             '```', ' '.join('%s=%s' % kv for kv in env.items()) +
             " C11TESTER='-x%d -s <seed> --record-findings=case%%d.scr %s --result-file=result.json' %s"
             % (execs, extra, cmd), '```', '', '| seed | executions | buggy | with races | status |', '|---|---|---|---|---|']
    out = []
    for s in seeds:
        sd = os.path.join(cdir, 's%d' % s)
        r = calibrate.campaign(b, harness, build, sd, '-x%d -s %d --record-findings=case%%d.scr %s' % (execs, s, extra), tmo)
        img = os.path.join(sd, 'image.jpg')
        if os.path.islink(img):
            os.remove(img)
        out.append({'seed': s, 'executions': r.get('executions'), 'buggy': r.get('buggy'),
                    'race_executions': r.get('race_executions'), 'status': r.get('status'), 'rc': r['_rc']})
        lines.append('| %d | %s | %s | %s | %s |' % (s, r.get('executions'), r.get('buggy'), r.get('race_executions'), r.get('status')))
    open(os.path.join(cdir, 'CAMPAIGN.md'), 'w').write('\n'.join(lines) + '\n')
    return out


def make_run(bench, mid, arm, model, rep, minutes=60, a1_seeds=None, a1_execs=None, run_id=None):
    if arm not in ARMS:
        sys.exit('arm must be one of %s' % (ARMS,))
    b = load_bench(bench)
    m = load_mutant(bench, mid)
    d = build_mutant.build(bench, mid, quiet=True)
    run_id = run_id or new_run_id()
    rd = os.path.join(RUNROOT, run_id)
    os.makedirs(rd)
    # src: a reflink/full copy (subjects could write a hard link through), uniform mtimes
    copytree_fast(os.path.join(d, 'src'), os.path.join(rd, 'src'))
    for root, dirs, files in os.walk(os.path.join(rd, 'src')):
        for f in files:
            if f.endswith(('.orig', '.rej')):
                os.remove(os.path.join(root, f))
    stamp = int(subprocess.check_output(['git', '-C', b['source']['repo'], 'log', '-1', '--format=%ct',
                                         b['source']['sha']], text=True))
    normalize_mtimes(os.path.join(rd, 'src'), stamp)
    # build: hard links (the cached build is read-only)
    os.makedirs(os.path.join(rd, 'build'))
    for k in os.listdir(os.path.join(d, 'build')):
        if arm == 'A0' and k == 'c11':
            continue
        linktree(os.path.join(d, 'build', k), os.path.join(rd, 'build', k))
    os.makedirs(os.path.join(rd, 'harness'))
    for f in b['harness']:
        shutil.copy2(os.path.join(b['_dir'], f), os.path.join(rd, 'harness', os.path.basename(f)))
    if arm != 'A0':
        lock = tool_lock()
        linktree(lock['tool_dir'], os.path.join(rd, 'tool'))
        for f in lock.get('run_doc_exclude', []):
            p = os.path.join(rd, 'tool', f)
            if os.path.exists(p):
                os.remove(p)
    for x in ('scratch', 'tmp'):
        os.makedirs(os.path.join(rd, x))
    open(os.path.join(rd, 'README.md'), 'w').write(make_readme(b, arm, rd))
    a1 = None
    if arm == 'A1':
        a1c = b.get('a1_campaign', b.get('calibrate', {}))
        k = a1_seeds or a1c.get('seeds', 4)
        n = a1_execs or a1c.get('executions', 200)
        seeds = [random.SystemRandom().randrange(1, 2**31) for _ in range(k)]
        a1 = {'seeds': seeds, 'executions': n, 'summary': run_campaign(b, rd, seeds, n)}
    arm_text = open(os.path.join(EVAL, 'arms', arm + '.md')).read().strip()
    prompt = open(os.path.join(EVAL, 'prompts', 'subject.md.tmpl')).read()
    prompt = (prompt.replace('{{RUN_DIR}}', rd).replace('{{RUN_ID}}', run_id)
              .replace('{{ARM_TEXT}}', arm_text).replace('{{MINUTES}}', str(minutes)))
    pp = os.path.join(rd, 'PROMPT.md')
    open(pp, 'w').write(prompt)
    os.makedirs(os.path.join(EVAL, 'runs', run_id), exist_ok=True)
    row = {'run_id': run_id, 'bench': bench, 'mutant': mid, 'kind': m.get('kind'), 'stratum': m.get('stratum'),
           'arm': arm, 'model': model, 'rep': rep, 'created': now(), 'run_dir': rd,
           'build_dir': d, 'build_key': os.path.basename(d),
           'tool_commit': tool_lock()['c11tester']['commit'], 'minutes': minutes,
           'prompt': pp, 'prompt_sha256': sha256_bytes(prompt.encode()), 'prompt_text': prompt,
           'a1_campaign': a1}
    os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
    with open(MANIFEST, 'a') as f:
        f.write(json.dumps(row) + '\n')
    return run_id, pp


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('bench')
    ap.add_argument('mid')
    ap.add_argument('arm')
    ap.add_argument('model')
    ap.add_argument('rep', type=int)
    ap.add_argument('--minutes', type=int, default=60)
    ap.add_argument('--a1-seeds', type=int)
    ap.add_argument('--a1-execs', type=int)
    a = ap.parse_args()
    rid, pp = make_run(a.bench, a.mid, a.arm, a.model, a.rep, a.minutes, a.a1_seeds, a.a1_execs)
    print(rid)
    print(pp)


if __name__ == '__main__':
    main()
