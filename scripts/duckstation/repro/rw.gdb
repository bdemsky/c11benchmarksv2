set pagination off
set breakpoint pending on
break pthread_rwlock_rdlock
commands
silent
printf "rdlock %p\n", $rdi
bt 3
continue
end
break pthread_rwlock_wrlock
commands
silent
printf "wrlock %p\n", $rdi
bt 3
continue
end
break pthread_rwlock_unlock
commands
silent
printf "unlock %p\n", $rdi
continue
end
break pthread_rwlock_init
commands
silent
printf "init %p\n", $rdi
continue
end
break pthread_rwlock_tryrdlock
break pthread_rwlock_trywrlock
run --gtest_filter=CoreAudioStreamTest.ThreadedControlCalls
