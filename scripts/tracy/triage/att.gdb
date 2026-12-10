set pagination off
info threads
thread apply all bt 30
thread 1
frame function ModelChecker::switch_thread
info frame
p $rsp
x/8gx $rsp+0x7f0
p/x *(long*)($rsp+0x808)
p/x $fs_base
x/gx $fs_base+0x28
