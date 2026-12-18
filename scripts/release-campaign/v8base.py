import os,shlex,subprocess,glob
from pathlib import Path
B=Path(os.environ['B'])
V=B/'src/v8/v8'
lib=B/'wt-codexfix/release'
os.environ.update(C11TESTER_DIR=str(lib),CDSPASS_PLUGIN=str(lib/'libCDSPass.so'))
for mode in ('native','c11','guided'):
 kind='native' if mode=='native' else 'c11'
 os.chdir(V/'out'/kind)
 objects=[]
 for target in ('obj/third_party/googletest/gtest_main/gtest_main.o','obj/test/unittests/v8_unittests_sources/atomic-utils-unittest.o'):
  cmd=shlex.split(subprocess.check_output(['ninja','-t','commands',target],text=True).splitlines()[-1])
  output='/work/'+mode+'-'+Path(target).name
  cmd=[a.replace(target,output) for a in cmd]
  if mode=='guided' and 'atomic-utils' in target:
   i=cmd.index('-c')+1
   src=Path(cmd[i]).read_text()
   assert 'void Increment() {' in src
   src=src.replace('void Increment() {','void Increment() {\n    c11t::guided_scope op(4, byte_addr_, 1, 1);')
   cmd[i]='/work/atomic-guided.cc'
   Path(cmd[i]).write_text('#include "'+str(B/'wt-codexfix/include/c11t-guided.h')+'"\n'+src)
  subprocess.run(cmd,check=True)
  objects.append(output)
 cc='clang++-21' if mode=='native' else str(B/'bin/c++')
 subprocess.run([cc,'-fuse-ld=lld','-nostdlib++','-o','/work/v8-'+mode,*objects,*glob.glob('obj/third_party/googletest/gtest/*.o'),'obj/libv8_libbase.a','-Wl,--gc-sections',*glob.glob('obj/third_party/abseil-cpp/**/*.o',recursive=True),'obj/buildtools/third_party/libc++/libc++.a','obj/buildtools/third_party/libc++abi/libc++abi.a','-ldl','-lm','-pthread'],check=True)
