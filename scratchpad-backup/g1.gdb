set pagination off
set follow-fork-mode child
set detach-on-fork on
handle SIGSEGV nostop noprint pass
handle SIGFPE stop print
run
bt 12
frame 3
p *curr
p curr->print()
p (void*)curr->location
info symbol curr->location
x/2wx curr->location
