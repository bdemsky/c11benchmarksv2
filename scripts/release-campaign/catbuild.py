from pathlib import Path
import subprocess,os,shlex
B=Path(os.environ['B'])
R=B/'src/catboost'
lib=B/'wt-codexfix/release'
os.environ.update(C11TESTER_DIR=str(lib),CDSPASS_PLUGIN=str(lib/'libCDSPass.so'))
src=(R/'util/thread/lfqueue.h').read_text()
for kind,marker in enumerate(['void EnqueueImpl(TListNode* head, TListNode* tail) {','void DequeueAll(TCollection* res) {'],1):
 assert src.count(marker)==1
 src=src.replace(marker,marker+'\n        c11t::guided_scope guided(2, &JobQueue, 1, '+str(kind)+');')
src=src.replace('AsyncUnref(curRoot, toDeleteHead);\n    }\n    bool IsEmpty','guided.outcome(toDeleteHead ? 1 : 2);\n        AsyncUnref(curRoot, toDeleteHead);\n    }\n    bool IsEmpty')
assert 'guided.outcome' in src
Path('lfqueue.h').write_text('#include "c11t-guided.h"\n'+src)
Path('lfqueue_ut.cpp').write_bytes((R/'util/thread/lfqueue_ut.cpp').read_bytes())
os.chdir(R/'build-c11')
target='util/thread/ut/util-thread-ut'
commands=subprocess.check_output(['ninja','-t','commands',target],text=True).splitlines()
obj='util/thread/ut/CMakeFiles/util-thread-ut.dir/__/lfqueue_ut.cpp.o'
args=shlex.split(next(c for c in commands if ' -c ' in c and ' -o '+obj+' ' in c))
subprocess.run([args[0],'-I'+str(R/'util/thread'),'-I'+str(B/'wt-codexfix/include')]+args[1:args.index('-MD')]+['-c','/work/lfqueue_ut.cpp','-o','/work/lf.o'],check=True)
args=shlex.split(commands[-1].split(' && ')[1])
args[args.index(obj)]='/work/lf.o'
args[args.index(target)]='/work/lf'
args=[a if "dependency-file" not in a else "--dependency-file=/work/cat.d" for a in args]
subprocess.run(args,check=True)
