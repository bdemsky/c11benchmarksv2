set pagination off
set follow-fork-mode child
set detach-on-fork on
run --gtest_filter=CoreAudioStreamTest.ThreadedControlCalls
info inferiors
thread apply all bt 30
kill
