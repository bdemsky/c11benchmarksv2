set pagination off
set follow-fork-mode child
handle SIGALRM stop print
run
thread apply all bt 20
