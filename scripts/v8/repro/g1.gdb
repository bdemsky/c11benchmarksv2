set pagination off
set follow-fork-mode child
set detach-on-fork on
break v8::internal::MicrotaskQueue::SetUpDefaultMicrotaskQueue
run --gtest_filter=ConcurrentStringTest.InspectOneByteExternalizing
break cds_atomic_load16
continue
printf "ADDR %p\n", $rdi
x/2gx ($rdi & ~7)
kill
