info inferiors
info threads
bt 12
frame function ModelChecker::switch_thread
info frame
p $rsp
p/x $fs_base
x/gx $fs_base+0x28
x/gx $rsp+0x808
x/48gx $rsp+0x7c0
info proc mappings
