/* At -O2 fill() is vectorised into 16-byte stores, which CDSPass used not
 * to instrument at all: the race with thr's write to plain[3] went
 * unreported.  The stores are now reported in 8-byte chunks. */
// CFLAGS: -O2
// EXPECT: -g => Data race
#include <pthread.h>
#define N 64
int plain[N];
void *thr(void *a){ plain[3] = 9; return 0; }
__attribute__((noinline)) void fill(int *p, int n){ for (int i=0;i<n;i++) p[i] = i; }
int main(){
  pthread_t t;
  pthread_create(&t,0,thr,0);
  fill(plain, N);
  pthread_join(t,0);
  return 0;
}
