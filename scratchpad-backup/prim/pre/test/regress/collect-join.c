/* Memory-bounded mode (-m) freed a finished thread's last action, which
 * thrd_last_action still pointed to; joining the thread then synchronized
 * with the freed action (a crash in ClockVector::merge, about 1 run of 200
 * executions in 6). */
// EXPECT: -x200 -m 1 -f 1 => Number of buggy executions: 0
// EXPECT: -x200 -m 1 -f 1 -r => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <stdio.h>
atomic_int g;
void *t(void *a){ for(int i=0;i<300;i++){ atomic_int *p = malloc(sizeof(atomic_int)); atomic_store(p,i); atomic_fetch_add(p,1); atomic_load(p); atomic_fetch_add(&g,1);} return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t,0); pthread_join(a,0); pthread_join(b,0); return 0; }
