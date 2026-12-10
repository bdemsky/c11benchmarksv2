set pagination off
set debuginfod enabled off
set follow-fork-mode child
set detach-on-fork on
handle SIGSEGV stop print
run
bt 5
print trust
print model->params.trust
frame 2
print *this
