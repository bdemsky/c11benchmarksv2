#!/usr/bin/env python3
"""Build a mutant: export the pinned source, apply the patch, build each variant.

usage: build_mutant.py <bench> <mid> [--force] [--kinds c11,native] [--patch FILE --tag TAG]

Output (cached by the hash of patch + source sha + tool commit + the bench's build files):
  eval/builds/<bench>/<mid>/<key>/src/          the patched source (no .git)
  eval/builds/<bench>/<mid>/<key>/build/<kind>/  one dir per variant (bench.yaml build.kinds)
  eval/builds/<bench>/<mid>/<key>/build/<copy>   extra files (bench.yaml build.copy)
  eval/builds/<bench>/<mid>/<key>/build.json     what was built, from what
  eval/builds/<bench>/<mid>/current -> <key>
--patch/--tag build an arbitrary patch under <mid>/<tag>-<key>; --fix FILE --tag T applies FILE on
top of the mutant's patch (score.py's repair check)."""
import argparse, json, os, shutil, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evalcommon import *


def export_source(b, dst):
    """git archive of the pinned sha (or a copy of source.path if no repo)."""
    os.makedirs(dst)
    s = b['source']
    sh('git -C %s archive --format=tar %s | tar -x -C %s' % (s['repo'], s['sha'], dst))
    for p in s.get('drop', []):              # e.g. upstream CI files that are not needed
        q = os.path.join(dst, p)
        if os.path.isdir(q):
            shutil.rmtree(q)
        elif os.path.exists(q):
            os.remove(q)


def apply_patch(src, patch, log):
    if os.path.getsize(patch) == 0:
        return
    rc, out = sh('patch -p1 --forward --no-backup-if-mismatch -r - -d %s < %s' % (src, patch), check=False)
    open(log, 'a').write(out)
    if rc != 0:
        raise RuntimeError('patch %s does not apply:\n%s' % (patch, out))


def build(bench, mid, force=False, kinds=None, patch=None, tag=None, quiet=False, fix=None):
    """Returns the build dir (…/<key>). Raises on failure.
    fix: a second patch applied on top of the mutant's (a subject's repair); needs tag."""
    b = load_bench(bench)
    if patch is None:
        patch = mutant_paths(bench, mid)[0]
    pbytes = open(patch, 'rb').read()
    fbytes = open(fix, 'rb').read() if fix else b''
    key = build_key(bench, mid, pbytes + fbytes)
    sub = key if not tag else '%s-%s' % (tag, key)
    base = os.path.join(BUILDS, bench, mid)
    d = os.path.join(base, sub)
    ok = os.path.join(d, 'build.json')
    kinds = kinds or b['build']['kinds']
    if os.path.exists(ok) and not force:
        done = json.load(open(ok))
        if all(k in done['kinds'] for k in kinds):
            if not quiet:
                print('cached', d)
            if not tag:
                _link_current(base, sub)
            return d
    if os.path.exists(d):
        shutil.rmtree(d)
    os.makedirs(d)
    log = os.path.join(d, 'build.log')
    src = os.path.join(d, 'src')
    t0 = time.time()
    export_source(b, src)
    apply_patch(src, patch, log)
    if fix:
        apply_patch(src, fix, log)
    env = dict(os.environ, TOOL=tool_dir())
    env.update({k: str(v) for k, v in b['build'].get('env', {}).items()})
    script = os.path.join(b['_dir'], b['build']['script'])
    vm = b['build'].get('vmem_kb', VMEM_KB)
    tmo = b['build'].get('timeout', 1800)
    for k in kinds:
        out = os.path.join(d, 'build', k)
        rc, _ = sh(limited('bash %s %s %s %s' % (script, src, out, k), tmo, vm), env=env, log=log, check=False)
        if rc != 0:
            raise RuntimeError('build %s failed (rc=%d); see %s' % (k, rc, log))
    for c in b['build'].get('copy', []):
        dst = os.path.join(d, 'build', c['to'])
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(c['from'], dst)
    # read-only, so run dirs can hard-link the binaries safely
    sh('chmod -R a-w %s' % os.path.join(d, 'build'))
    info = {'bench': bench, 'mid': mid, 'key': key, 'tag': tag, 'patch': os.path.abspath(patch),
            'patch_sha256': sha256_bytes(pbytes), 'fix': fix and os.path.abspath(fix), 'source_sha': b['source']['sha'],
            'tool_commit': tool_lock()['c11tester']['commit'], 'kinds': kinds,
            'built_at': now(), 'seconds': round(time.time() - t0, 1)}
    json.dump(info, open(ok, 'w'), indent=1)
    if not tag:
        _link_current(base, sub)
    if not quiet:
        print('built', d, '(%.0f s)' % info['seconds'])
    return d


def _link_current(base, sub):
    cur = os.path.join(base, 'current')
    if os.path.islink(cur) and os.readlink(cur) == sub:
        return
    tmp = cur + '.new'
    if os.path.lexists(tmp):
        os.remove(tmp)
    os.symlink(sub, tmp)
    os.replace(tmp, cur)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('bench')
    ap.add_argument('mid')
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--kinds')
    ap.add_argument('--patch')
    ap.add_argument('--tag')
    ap.add_argument('--fix', help='a second patch on top of the mutant (needs --tag)')
    a = ap.parse_args()
    if (a.patch or a.fix) and not a.tag:
        sys.exit('--patch/--fix need --tag')
    build(a.bench, a.mid, a.force, a.kinds.split(',') if a.kinds else None, a.patch, a.tag, fix=a.fix)


if __name__ == '__main__':
    main()
