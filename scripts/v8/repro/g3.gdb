set pagination off
set follow-fork-mode child
set detach-on-fork on
set breakpoint pending on
handle SIGSEGV nostop noprint pass
break v8::internal::MicrotaskQueue::SetUpDefaultMicrotaskQueue
run --gtest_filter=ConcurrentStringTest.InspectOneByteExternalizing
break ModelExecution::convertNonAtomicStore if ((unsigned long)$rsi & ~15UL) == 0x3f0402000840
commands
bt 12
continue
end
break raceCheckWrite64 if ((unsigned long)$rsi & ~15UL) == 0x3f0402000840
commands
bt 6
continue
end
break raceCheckWrite32 if ((unsigned long)$rsi & ~15UL) == 0x3f0402000840
commands
bt 6
continue
end
break raceCheckWrite16 if ((unsigned long)$rsi & ~15UL) == 0x3f0402000840
commands
bt 6
continue
end
break raceCheckWriteMemop if ((unsigned long)$rsi & ~0xfffffUL) == 0x3f0402000000
commands
printf "memop %p %lu\n", $rsi, $rdx
bt 6
continue
end
continue
