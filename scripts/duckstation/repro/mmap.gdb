set pagination off
set follow-fork-mode child
set detach-on-fork on
set breakpoint pending on
break mmap if $rsi > 16000000
commands
bt 20
continue
end
run --gtest_filter=CoreAudioStreamTest.ThreadedControlCalls
