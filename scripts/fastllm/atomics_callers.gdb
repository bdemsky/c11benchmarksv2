set pagination off
set breakpoint pending on
set follow-fork-mode child
break model_rmw_action_helper
run
delete
rbreak ^cds_atomic_
commands 2-200
silent
bt 2
continue
end
continue
