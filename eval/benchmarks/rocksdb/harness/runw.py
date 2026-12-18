import json, os, re, shlex, subprocess, sys
here, bd = sys.argv[1], os.path.abspath(sys.argv[2])
table = [l.rstrip('\n').split('\t') for l in open(os.path.join(here, 'workloads.tsv'))
         if l.strip() and not l.startswith('#')]
W = {r[0]: r for r in table}
names = sys.argv[3:] or [r[0] for r in table]
for n in names:
    if n not in W:
        sys.exit('unknown workload %s (have: %s)' % (n, ' '.join(W)))
opts = os.environ.get('C11TESTER')
m = re.search(r'--result-file[= ](\S+)', opts or '')
result = m and m.group(1)
tmo = os.environ.get('TMO', '1200')
worst, parts = 0, []
for n in names:
    _, cwd, prog, args = (W[n] + [''])[:4]
    env = dict(os.environ)
    if opts is not None:
        # the program runs in its own directory: make output names absolute, prefixed per workload
        pre = lambda f: os.path.join(os.path.abspath(os.path.dirname(f) or '.'), n + '.' + os.path.basename(f))
        o = re.sub(r'(--result-file[= ])(\S+)', lambda k: k.group(1) + pre(k.group(2)), opts)
        o = re.sub(r'(--record-findings[= ])(\S+)', lambda k: k.group(1) + pre(k.group(2)), o)
        o = re.sub(r'(--record[= ])(\S+)', lambda k: k.group(1) + pre(k.group(2)), o)
        env['C11TESTER'] = o
    wd = os.path.join(bd, cwd) if cwd not in ('', '.') else bd
    cmd = '%s timeout -s KILL %s bash -c %s' % (shlex.quote(os.path.join(here, 'dk')), tmo,
          shlex.quote('cd %s && export TEST_TMPDIR=$(mktemp -d /tmp/wl.XXXXXX) && exec %s %s'
                      % (shlex.quote(wd), shlex.quote(os.path.join(bd, prog)), args)))
    with open(n + '.out', 'w') as f:
        rc = subprocess.call(cmd, shell=True, env=env, stdout=f, stderr=subprocess.STDOUT)
    print('%s: exit %d (output in %s.out)' % (n, rc, n), flush=True)
    worst = worst or rc
    if result:
        p = os.path.join(os.path.abspath(os.path.dirname(result) or '.'), n + '.' + os.path.basename(result))
        try:
            r = json.load(open(p))
        except Exception:
            r = {'status': 'no-result', 'races': [], 'bugs': [{'bug': 'workload %s died (rc=%d)' % (n, rc)}]}
        parts.append((n, r))
if result:
    M = {'workloads': {}, 'races': [], 'bugs': [], 'executions': 0, 'buggy': 0, 'race_executions': 0}
    for n, r in parts:
        M['workloads'][n] = {k: r.get(k) for k in ('status', 'executions', 'buggy', 'race_executions')}
        for x in r.get('races', []):
            M['races'].append(dict(x, workload=n))
        for x in r.get('bugs', []):
            M['bugs'].append(dict(x, workload=n, bug='%s [%s]' % (x.get('bug', ''), n)))
        for k in ('executions', 'buggy', 'race_executions'):
            M[k] += r.get(k) or 0
        if M.get('first_race_execution') is None and r.get('first_race_execution') is not None:
            M['first_race_execution'] = r['first_race_execution']
            M['first_race_workload'] = n
    M['status'] = ','.join(sorted(set(str(r.get('status')) for _, r in parts)))
    json.dump(M, open(result, 'w'), indent=1)
sys.exit(1 if worst else 0)
