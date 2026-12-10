set pagination off
set follow-fork-mode child
set breakpoint pending on
break pthread_rwlock_wrlock
break pthread_rwlock_rdlock
break pthread_rwlock_unlock
break pthread_rwlock_init
run
set $i=0
while $i<14
  x/8wx $rdi
  bt 4
  set $i=$i+1
  continue
end
