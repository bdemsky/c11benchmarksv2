set pagination off
set follow-fork-mode child
catch syscall exit_group
run
bt 25
info threads
