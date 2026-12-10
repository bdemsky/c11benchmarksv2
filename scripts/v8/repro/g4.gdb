set pagination off
set follow-fork-mode child
set detach-on-fork on
run --gtest_filter=ConcurrentStringTest.InspectOneByteExternalizing
bt 25
info registers rip
x/i $pc
kill
