set pagination off
set debuginfod enabled off
set follow-fork-mode child
set detach-on-fork on
set print thread-events off
set print inferior-events off
handle SIGSEGV nostop noprint pass
handle SIGUSR2 stop print nopass
catch signal SIGUSR2
commands
bt 10
echo ----\n
continue
end
run > /dev/null 2>&1
