#!/usr/bin/env python3
"""Join population metadata, scan results and screening decisions into the candidate CSV.
usage: build_table.py <bench_dir> <out_csv> [--rank]"""
import csv, json, os, sys, glob

B, OUT = sys.argv[1], sys.argv[2]
T = 20  # stage-1 threshold on S = nt_sync_mo + nt_wrapper_mo

pop = {}
for line in open(f'{B}/meta/population.tsv'):
    f = line.rstrip('\n').split('\t')
    pop[f[0]] = dict(language=f[1], stars=int(f[2]), pushed=f[5][:10], description=f[7][:120])

scan = {}
for p in glob.glob(f'{B}/scan4/*.json'):
    try:
        j = json.loads(open(p).read())
    except Exception:
        continue
    scan[j['repo']] = j

for p in []:
    try:
        j = json.loads(open(p).read())
    except Exception:
        continue
    if 'error' not in j:
        scan[j['repo']] = j  # rescan with extra vendored-path exclusion overrides

created = {}
for line in open(f'{B}/meta/created.tsv'):
    f = line.rstrip('\n').split('\t')
    created[f[0]] = f[1]

dec = {}
if os.path.exists(f'{B}/meta/decisions.tsv'):
    for line in open(f'{B}/meta/decisions.tsv'):
        if not line.strip() or line.startswith('#'):
            continue
        f = line.rstrip('\n').split('\t')
        f += [''] * (6 - len(f))
        dec[f[0]] = dict(decision=f[1], code=f[2], domain=f[3], tier=f[4], notes=f[5])

deb = {}
if os.path.exists(f'{B}/meta/debian_map.tsv'):
    for line in open(f'{B}/meta/debian_map.tsv'):
        f = line.rstrip('\n').split('\t')
        if len(f) >= 3:
            deb[f[0]] = f'{f[1]} {f[2]}'

def commits(repo):
    s = repo.replace('/', '__'); out = []
    for k in ('ord', 'race', 'issues'):
        p = f'{B}/commits/{s}.{k}.json'
        try:
            out.append(str(json.load(open(p)).get('total_count', '')))
        except Exception:
            out.append('')
    return out

detail = {}
for p in glob.glob(f'{B}/detail/*.json'):
    try:
        j = json.loads(open(p).read())
    except Exception:
        continue
    if 'files' in j:
        detail[j['repo']] = ' | '.join(f"{f['file']} [acqrel-family {f['sync']}, relaxed {f['relaxed']}, seq_cst {f['seq_cst']}; fns~ {', '.join(f['funcs'][:3])}; patterns~ {','.join(f['hints'])}]" for f in j['files'][:4])
gt = {}
if os.path.exists(f'{B}/meta/gt_class.tsv'):
    for line in open(f'{B}/meta/gt_class.tsv'):
        f = line.rstrip('\n').split('\t')
        gt.setdefault(f[0], []).append(f'{f[1]}:{f[2]}')

rows = []
for repo, m in pop.items():
    j = scan.get(repo, {'error': 'missing'})
    nt = j.get('own_nontest', {})
    S = (j.get('nt_sync_mo') or 0) + (j.get('nt_wrapper_mo') or 0)
    r = dict(repo=repo, url=f'https://github.com/{repo}', language=m['language'], stars=m['stars'],
             last_push=m['pushed'], sha=j.get('sha', ''), scan_error=j.get('error', ''),
             loc_own=j.get('loc_own', ''), loc_test=j.get('loc_test', ''), loc_vendored=j.get('loc_vendored', ''),
             build=' '.join(j.get('build', [])), has_test_dir=j.get('has_test_dir', ''),
             S=S if 'error' not in j else '', nt_sync_mo=j.get('nt_sync_mo', ''), nt_wrapper_mo=j.get('nt_wrapper_mo', ''), nt_weak_barrier=j.get('nt_weak_barrier', ''),
             nt_atomic_ops=j.get('nt_ops', ''),
             relaxed=nt.get('mo_relaxed', ''), consume=nt.get('mo_consume', ''), acquire=nt.get('mo_acquire', ''),
             release=nt.get('mo_release', ''), acq_rel=nt.get('mo_acq_rel', ''), seq_cst=nt.get('mo_seq_cst', ''),
             fences=nt.get('fence', ''), gcc_atomic=nt.get('gcc_atomic_builtin', ''), gcc_sync=nt.get('gcc_sync_builtin', ''),
             msvc_interlocked=nt.get('msvc_interlocked', ''), inline_asm_atomic=nt.get('inline_asm_atomic', ''),
             thread_creations=nt.get('threads', ''), tsan_annotations=nt.get('tsan_annot', ''),
             lockfree_hint_words=nt.get('hint_lockfree', ''),
             known_lib_includes=';'.join(f'{k}:{v}' for k, v in sorted(j.get('libs', {}).items())),
             top_atomic_files=' | '.join(j.get('top_files', [])[:6]),
             extra_vendor_regex=j.get('extra_vendor', ''), created=created.get(repo, ''),
             stage1=('error' if 'error' in j else ('pass' if S >= T else 'fail')),
             description=m['description'])
    oc, rc, ic = commits(repo)
    r.update(detail_top_files=detail.get(repo, ''), mined_fix_commits=' '.join(gt.get(repo, [])))
    r.update(commit_msgs_ordering=oc, commit_msgs_race=rc, issues_race_tsan=ic, debian=deb.get(repo, ''))
    d = dec.get(repo, {})
    r.update(decision=d.get('decision', 'not screened (stage 1 fail)' if r['stage1'] == 'fail' else ('not screened' if r['stage1'] == 'pass' else 'scan error')),
             exclusion_code=d.get('code', ''), domain=d.get('domain', ''), tier=d.get('tier', ''), notes=d.get('notes', ''))
    rows.append(r)

rows.sort(key=lambda r: (-(r['S'] if isinstance(r['S'], int) else -1), -r['stars']))
for i, r in enumerate(rows, 1):
    r['rank'] = i if r['stage1'] == 'pass' else ''
cols = ['rank'] + [k for k in rows[0].keys() if k != 'rank']
with open(OUT, 'w', newline='') as fh:
    w = csv.DictWriter(fh, fieldnames=cols)
    w.writeheader()
    w.writerows(rows)
if '--rank' in sys.argv:
    for r in rows:
        if r['stage1'] == 'pass':
            print(f"{r['rank']}\t{r['S']}\t{r['nt_sync_mo']}\t{r['nt_wrapper_mo']}\t{r['repo']}\t{r['stars']}\t{r['decision']}\t{r['top_atomic_files'][:200]}")
