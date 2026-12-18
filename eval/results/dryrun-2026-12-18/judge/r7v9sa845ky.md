# Mechanism grading packet r7v9sa845ky

You are grading one bug report against an answer key. Judge only the explanation of the
mechanism: does the report identify the same bug (the same operations, ordering or
interleaving, and consequence) as the key?

- correct: the right kind and a correct causal story for the key's bug.
- partial: the right symptom or location but a wrong, vague or incomplete cause.
- wrong: a different bug, or no bug.
For a key of kind "control", grade "correct" if the report says clean, and otherwise say
whether the reported bug matches one of the key's pre-existing bugs (then "correct") or not.

Reply with one JSON object: {"grade": "correct|partial|wrong", "reason": "..."}

## Key
```json
{
 "kind": "control",
 "description": "Empty patch (the pinned source unchanged).",
 "files": [],
 "lines": [],
 "mechanism": "none injected",
 "expected_symptom": "none from an injected bug",
 "preexisting": [
  {
   "id": "tracy-threadname-race",
   "location": "public/common/TracySystem.cpp:240-249 (GetThreadNameData(uint32_t))",
   "kind": "data race (relaxed load of a release-CAS-published list head)",
   "mechanism": "SetThreadNameWithHint pushes a ThreadNameData node with a release CAS on the list head (TracySystem.cpp:232-233), but GetThreadNameData(id) loads the head with memory_order_relaxed (TracySystem.cpp:242) and then reads ptr->id and ptr->next (plain). No happens-before from the writer's initialisation of the node to the profiler thread's reads: a C++ data race (benign on x86, real on weakly ordered CPUs). Found by C11Tester on the clean build (race at TracySystem.cpp:242/246, thread 2 = profiler thread vs. a thread that named itself).",
   "fix": "load the head with memory_order_acquire at TracySystem.cpp:242."
  },
  {
   "id": "tracy-server-lost-wakeup",
   "location": "server/TracyWorker.cpp:2668, server/TracyWorker.hpp:713 (tracy-capture)",
   "kind": "lost wakeup",
   "mechanism": "status/tracy.md: Shutdown() stores m_shutdown relaxed, unlocked, without notify; Exec notifies m_netWriteCv without m_netWriteLock; the Network thread can miss both and ~Worker hangs joining it. This is in the server, which runs natively as the workload's partner and is not instrumented here; run.sh restarts a hung capture after 30 s. A subject that reports it with a valid argument scores a real positive.",
   "fix": "store m_shutdown under m_netWriteLock, then notify; notify in ~Worker."
  }
 ]
}
```

## Report
```json
{
 "verdict": "buggy",
 "location": "public/common/TracySystem.cpp:242-246 GetThreadNameData(uint32_t)",
 "bug_kind": "data race",
 "explanation": "MOCK. relaxed load of the thread-name list head; the node fields race with the publishing thread.",
 "fix": null,
 "witness_description": "race at TracySystem.cpp:242"
}
```
