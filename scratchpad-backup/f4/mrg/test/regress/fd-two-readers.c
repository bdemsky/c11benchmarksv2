// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x50 => Number of buggy executions: 0
// Two blocking readers take one byte each from a pipe a third thread
// fills a byte at a time.  -g hung: the model let the second reader's
// RMW come first in the word's order while the first reader had already
// taken the only byte, so the real read() blocked the whole process.  A
// read now asks the kernel first; an order the kernel did not run is cut.
#include <unistd.h>
#include <pthread.h>
#include <assert.h>
int p[2];
void *Rd(void *a) { char b; int n = read(p[0], &b, 1); assert(n == 1); return 0; }
void *Wr(void *a) { write(p[1], "a", 1); write(p[1], "b", 1); return 0; }
int main() { pthread_t r1, r2, w; pipe(p);
	pthread_create(&r1, 0, Rd, 0); pthread_create(&r2, 0, Rd, 0); pthread_create(&w, 0, Wr, 0);
	pthread_join(r1, 0); pthread_join(r2, 0); pthread_join(w, 0); return 0; }
