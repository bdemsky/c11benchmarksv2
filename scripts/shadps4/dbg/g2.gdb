set pagination off
set breakpoint pending on
set follow-fork-mode child
handle SIGSEGV nostop noprint pass
handle SIGFPE stop print
break execution.cc:480
commands
silent
printf "select: curr seq=%d tid=%d type=%d val=%lx size=%d\n", curr->seq_number, curr->tid, curr->type, curr->value, rf_set->_size
continue
end
break execution.cc:500
commands
silent
printf "  rejected rf seq=%d tid=%d type=%d val=%lx\n", rf->seq_number, rf->tid, rf->type, rf->value
continue
end
run
bt 4
