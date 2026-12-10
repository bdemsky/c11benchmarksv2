set pagination off
set follow-fork-mode child
set detach-on-fork off
set schedule-multiple on
set print inferior-events off
set print thread-events off
handle SIGPIPE nostop noprint pass
handle SIGABRT stop print
run
bt 40
info inferiors
