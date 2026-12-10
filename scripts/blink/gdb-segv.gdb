set pagination off
set follow-fork-mode child
handle SIGSEGV stop nopass
run
bt 8
x/4i $pc
info registers rip rax rcx rdx rdi rsi
