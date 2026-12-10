/* main initialises an array of atomics plainly; two threads then touch
 * each element atomically for the first time.  Each first access converts
 * the plain store, and convertNonAtomicStore looked for the storing
 * thread's action at the store's clock by walking the trace backwards:
 * quadratic (40000 elements took 32 s, now 0.1 s). */
// TIMEOUT: 20
// EXPECT: -x2 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#define N 40000
atomic_int arr[N];
atomic_int go;
void *t(void *a){
  long id=(long)a;
  for(int i=id;i<N;i+=2) atomic_fetch_add_explicit(&arr[i],1,memory_order_relaxed);
  return 0; }
int main(){ pthread_t a,b;
  atomic_store(&go,1);
  for(int i=0;i<N;i++) *(int*)&arr[i] = 7;
  pthread_create(&a,0,t,(void*)0); pthread_create(&b,0,t,(void*)1);
  pthread_join(a,0); pthread_join(b,0); return 0; }
