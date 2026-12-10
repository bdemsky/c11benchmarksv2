set pagination off
set follow-fork-mode child
handle SIGSEGV stop print
run
bt 10
frame 0
info locals
p *curr
info registers rip
x/6i $pc-12
