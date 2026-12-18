"""Shared helpers for the eval scripts (stdlib + PyYAML)."""
import hashlib, json, os, random, shutil, subprocess, sys, time

import yaml

EVAL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BENCHROOT = os.path.dirname(EVAL)                 # /home/bdemsky/mc/benchmarks
RUNROOT = os.environ.get('EVAL_RUNROOT', '/home/bdemsky/mc/eval-runs')
BUILDS = os.path.join(EVAL, 'builds')
MANIFEST = os.path.join(EVAL, 'runs', 'manifest.jsonl')
VMEM_KB = 8000000                                  # ulimit -v for every tool process
ARMS = ('A0', 'A1', 'A2', 'A3')


def load_yaml(path):
    with open(path) as f:
        return yaml.safe_load(f) or {}


def dump_yaml(obj, path):
    tmp = path + '.tmp'
    with open(tmp, 'w') as f:
        yaml.safe_dump(obj, f, sort_keys=False, default_flow_style=False, width=100, allow_unicode=True)
    os.replace(tmp, path)


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''):
            h.update(b)
    return h.hexdigest()


def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()


def tool_lock():
    return load_yaml(os.path.join(EVAL, 'tool.lock'))


def tool_dir():
    return tool_lock()['tool_dir']


def bench_dir(bench):
    return os.path.join(EVAL, 'benchmarks', bench)


def load_bench(bench):
    b = load_yaml(os.path.join(bench_dir(bench), 'bench.yaml'))
    b['_dir'] = bench_dir(bench)
    return b


def mutant_paths(bench, mid):
    d = os.path.join(bench_dir(bench), 'mutants')
    return os.path.join(d, mid + '.patch'), os.path.join(d, mid + '.yaml')


def load_mutant(bench, mid):
    p, y = mutant_paths(bench, mid)
    m = load_yaml(y)
    m['_patch'] = p
    m['_yaml'] = y
    return m


def build_key(bench, mid, patch_bytes=None):
    """Cache key: the patch, the bench's build files, the frozen tool."""
    b = load_bench(bench)
    if patch_bytes is None:
        patch_bytes = open(mutant_paths(bench, mid)[0], 'rb').read()
    h = hashlib.sha256()
    h.update(patch_bytes)
    h.update(b['source']['sha'].encode())
    h.update(json.dumps(tool_lock()['sha256'], sort_keys=True).encode())
    for f in b['build'].get('inputs', []) + [b['build']['script']]:
        h.update(open(os.path.join(b['_dir'], f), 'rb').read())
    return h.hexdigest()[:12]


def build_path(bench, mid):
    """eval/builds/<bench>/<mid>/ -> current (symlink to the hash dir)."""
    return os.path.join(BUILDS, bench, mid, 'current')


def limited(cmd, timeout, vmem_kb=VMEM_KB):
    """A bash command line with ulimit -v and timeout -s KILL around cmd (a string)."""
    return 'ulimit -v %d; exec timeout -s KILL %d %s' % (vmem_kb, timeout, cmd)


def sh(cmd, cwd=None, env=None, log=None, check=True):
    """Run a bash command, output to log (a path) or captured; returns (rc, output)."""
    out = open(log, 'ab') if log else subprocess.PIPE
    p = subprocess.run(['bash', '-c', cmd], cwd=cwd, env=env, stdout=out, stderr=subprocess.STDOUT)
    if log:
        out.close()
        text = ''
    else:
        text = p.stdout.decode(errors='replace')
    if check and p.returncode != 0:
        raise RuntimeError('command failed (rc=%d): %s\n%s' % (p.returncode, cmd, text[-3000:]))
    return p.returncode, text


def copytree_fast(src, dst):
    """cp -a --reflink=auto (a COW copy where the file system allows it)."""
    subprocess.run(['cp', '-a', '--reflink=auto', src, dst], check=True)


def linktree(src, dst):
    """Hard-link copy of a read-only tree (cp -al); falls back to a reflink copy."""
    r = subprocess.run(['cp', '-al', src, dst], stderr=subprocess.DEVNULL)
    if r.returncode != 0:
        if os.path.exists(dst):
            shutil.rmtree(dst)
        copytree_fast(src, dst)


def new_run_id():
    return 'r' + ''.join(random.SystemRandom().choice('0123456789abcdefghjkmnpqrstvwxyz') for _ in range(10))


def manifest_rows():
    if not os.path.exists(MANIFEST):
        return []
    return [json.loads(l) for l in open(MANIFEST) if l.strip()]


def manifest_get(run_id):
    rows = [r for r in manifest_rows() if r['run_id'] == run_id]
    if not rows:
        sys.exit('run %s not in %s' % (run_id, MANIFEST))
    return rows[-1]


def free_port():
    import socket
    s = socket.socket()
    s.bind(('127.0.0.1', 0))
    p = s.getsockname()[1]
    s.close()
    return p


def now():
    return time.strftime('%Y-%m-%dT%H:%M:%S%z')
