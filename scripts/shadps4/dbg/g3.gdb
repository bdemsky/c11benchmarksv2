set pagination off
set breakpoint pending on
set follow-fork-mode child
handle SIGSEGV nostop noprint pass
handle SIGFPE stop print
break execution.cc:480
commands
silent
printf "select: curr seq=%d tid=%d type=%d val=%lx size=%d\n", curr->seq_number, curr->tid, curr->type, curr->value, rf_set->_size
set $i = 0
while $i < rf_set->_size
  set $r = rf_set->array[$i]
  printf "   cand %d: seq=%d tid=%d type=%d val=%lx\n", $i, $r->seq_number, $r->tid, $r->type, $r->value
  set $i = $i + 1
end
continue
end
break ModelExecution::read_from
commands
silent
printf "  read_from: curr seq=%d <- rf seq=%d tid=%d type=%d val=%lx\n", act->seq_number, rf->seq_number, rf->tid, rf->type, rf->value
continue
end
break ModelExecution::convertNonAtomicStore
commands
silent
printf "  convertNonAtomicStore\n"
continue
end
run
