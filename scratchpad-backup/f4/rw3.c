// rwlock users whose canonical thread ids are above 11 share lock word 0
#include <pthread.h>
#include <stdio.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER; int h;
void *dummy(void *a){ return 0; }
void *rd(void *a){ long r; pthread_rwlock_rdlock(&rw); r = h; pthread_rwlock_unlock(&rw); return (void *)r; }
void *tw(void *a){ long r = 0; if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = 2; return (void *)r; }
int main(){ pthread_t p[3]; void *r[3] = {0,0,0};
  for (int i = 0; i < ND; i++) { pthread_t d; pthread_create(&d,0,dummy,0); pthread_join(d,0); }
  pthread_create(&p[0],0,rd,0); pthread_create(&p[1],0,TW,0);
#if NT > 2
  pthread_create(&p[2],0,rd,0);
#endif
  for (int i = 0; i < NT; i++) pthread_join(p[i],&r[i]);
  dprintf(2,"OUT %d %ld %ld %ld\n", h, (long)r[0], (long)r[1], (long)r[2]); return 0; }
