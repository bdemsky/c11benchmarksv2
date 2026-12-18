import os,subprocess,shlex
from pathlib import Path
B=Path(os.environ['B'])
R=B/'src/rocksdb'
lib=B/'wt-codexfix/release'
os.environ.update(C11TESTER_DIR=str(lib),CDSPASS_PLUGIN=str(lib/'libCDSPass.so'))
src=(R/'memtable/inlineskiplist.h').read_text()
for marker,kind in [('Node* Next(int n) {',1),('bool CASNext(int n, Node* expected, Node* x) {',2)]:
 assert src.count(marker)==1
 src=src.replace(marker,marker+f'\n    c11t::guided_scope scope(1, &next_[0] - n, 1, {kind}, n + 1);')
src=src.replace('return (&next_[0] - n)->CasStrong(expected, x);','bool ok = (&next_[0] - n)->CasStrong(expected, x); scope.outcome(ok ? 1 : 2); return ok;')
Path('memtable').mkdir(exist_ok=True)
Path('memtable/inlineskiplist.h').write_text('#include "c11t-guided.h"\n'+src)
os.chdir(R/'build-c11')
commands=subprocess.check_output(['ninja','-t','commands','inlineskiplist_test'],text=True).splitlines()
obj='CMakeFiles/inlineskiplist_test.dir/memtable/inlineskiplist_test.cc.o'
args=shlex.split(next(c for c in commands if ' -c ' in c and ' -o '+obj+' ' in c))
subprocess.run([args[0],'-I/work','-I'+str(B/'wt-codexfix/include')]+args[1:args.index('-MD')]+['-c',args[-1],'-o','/work/rocks.o'],check=True)
args=shlex.split(commands[-1].split(' && ')[1])
subprocess.run(args[:args.index('-Xlinker')]+['/work/rocks.o','-o','/work/rocks']+args[args.index('-o')+2:],check=True)
