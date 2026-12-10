import sys,re
B=sys.argv[1]
for l in open(sys.argv[2]):
    r,s=l.split(); p=f"{B}/patches/{r.replace('/','__')}_{s}.patch"
    t=open(p,errors='replace').read()
    subj=re.search(r'^Subject: (?:\[PATCH[^\]]*\] )?(.*(?:\n [^\n]*)*)',t,re.M)
    subj=subj.group(1).replace('\n','') if subj else '?'
    date=re.search(r'^Date: (.*)$',t,re.M); date=date.group(1)[5:16] if date else '?'
    files=re.findall(r'^diff --git a/(\S+)',t,re.M)
    mo=re.compile(r'memory_order|__ATOMIC_|std::atomic|_Atomic|atomic_thread_fence|acquire|release|relaxed|seq_cst|barrier|volatile|fence')
    chg=[x for x in t.split('\n') if (x.startswith('+') or x.startswith('-')) and not x.startswith('+++') and not x.startswith('---') and mo.search(x)]
    nontest=[f for f in files if not re.search(r'(?i)(^|/)[^/]*(test|bench)[^/]*/|_test\.|test_|mysql-test/',f)]
    print(f"{r}\t{s}\t{date.strip()}\t{len(files)}\t{len(nontest)}\t{len(chg)}\t{subj[:110]}\t{', '.join(nontest[:3])}")
