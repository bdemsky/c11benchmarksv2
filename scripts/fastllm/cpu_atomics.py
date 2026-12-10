"""Count atomic-operation lines of a source file that survive preprocessing in
the CPU-only build (compile_commands.json of build-native): compares the raw
file against the preprocessed output restricted to that file's own lines."""
import json, re, shlex, subprocess, sys
db = json.load(open(sys.argv[1]))
pat = re.compile(r'std::atomic|\.(load|store|exchange|fetch_add|fetch_sub|fetch_or|fetch_and|compare_exchange_weak|compare_exchange_strong)\s*\(|__atomic_|__sync_|atomic_thread_fence|memory_order')
for target in sys.argv[2:]:
    ent = [e for e in db if e['file'].endswith(target)]
    if not ent:
        print(target, 'not in CPU build'); continue
    e = ent[0]
    args = shlex.split(e['command'])
    i = args.index('-o'); del args[i:i+2]
    args = [a for a in args if a != '-c'] + ['-E']
    out = subprocess.run(args, cwd=e['directory'], capture_output=True, text=True).stdout
    raw = open(e['file']).read().splitlines()
    rawhits = {n+1 for n, l in enumerate(raw) if pat.search(l)}
    cur = None; ln = 0; kept = set()
    for l in out.splitlines():
        m = re.match(r'# (\d+) "([^"]*)"', l)
        if m:
            ln = int(m.group(1)); cur = m.group(2); continue
        if cur == e['file'] and pat.search(l):
            kept.add(ln)
        if cur == e['file']:
            ln += 1
    print(f'{target}: {len(rawhits)} atomic lines in source, {len(rawhits & kept)} survive CPU-only preprocessing')
    print('   surviving lines:', sorted(rawhits & kept)[:80])
