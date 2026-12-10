set pagination off
set follow-fork-mode child
set breakpoint pending on
break Thread::freeResources
commands
silent
printf "=== freeResources this=%p id=%d state=%d lwp=%d\n", this, this->id, this->state, $_thread
bt 12
cont
end
break Thread::complete
commands
silent
printf "=== complete this=%p id=%d gdbthr=%d\n", this, this->id, $_thread
bt 14
cont
end
run
bt 10
