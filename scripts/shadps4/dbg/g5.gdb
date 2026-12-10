set pagination off
set breakpoint pending on
set follow-fork-mode child
handle SIGSEGV nostop noprint pass
break ModelChecker::assert_bug(char const*, ...)
commands
silent
printf "=== assert_bug\n"
call (void) model->execution->print_summary()
call (void) fflush(0)
kill
quit
end
run
