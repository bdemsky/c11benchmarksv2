set pagination off
set follow-fork-mode child
set detach-on-fork on
break v8::internal::MicrotaskQueue::SetUpDefaultMicrotaskQueue
run --gtest_filter=ConcurrentStringTest.InspectOneByteExternalizing
watch -l *(long*)0x3f0402000848
continue
bt 8
continue
bt 8
continue
bt 8
kill
