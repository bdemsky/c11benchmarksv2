// EXPECT: -x3 => Number of buggy executions: 3
// EXPECT: -x3 => Deadlock detected
// EXPECT: -g => TruSt: buggy executions: 1
// A thread reads a pipe nobody writes.  Fuzzing slept in 1 ms slices
// forever (and memory grew); a blocked reader now waits as on a futex, so
// the deadlock is reported.
#include <unistd.h>
#include <pthread.h>
int p[2];
void *Rd(void *a) { char b; read(p[0], &b, 1); return 0; }
int main() { pthread_t r; pipe(p); pthread_create(&r, 0, Rd, 0); pthread_join(r, 0); return 0; }
