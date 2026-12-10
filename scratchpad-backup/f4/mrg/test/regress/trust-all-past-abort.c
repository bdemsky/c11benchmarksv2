/* trust-all-past-bug.c, with the bug an abort() (the crash handler) */
// CFLAGS: -DABORT
// EXPECT: -G => TruSt: complete executions: 2
// EXPECT: -G => TruSt: buggy executions: 1
#include "trust-all-past-bug.c"
