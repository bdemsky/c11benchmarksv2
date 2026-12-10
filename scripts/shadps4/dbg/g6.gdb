set pagination off
set breakpoint pending on
set follow-fork-mode child
set detach-on-fork on
handle SIGSEGV nostop noprint pass
break ModelChecker::assert_bug
commands
silent
printf "=== assert_bug hit\n"
info threads
thread apply all bt 25
call (void) model->execution->print_summary()
call (void) fflush(0)
kill
quit
end
run
