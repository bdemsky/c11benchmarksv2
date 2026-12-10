// EXPECT: -g => Deadlock detected
/* AB-BA, and each thread did an unrelated fetch-add first (the check must
 * look only at the reads that decided the block) */
#define CNT 1
#include <pthread.h>
#include <stdatomic.h>
pthread_mutex_t A = PTHREAD_MUTEX_INITIALIZER, B = PTHREAD_MUTEX_INITIALIZER;
atomic_int x;
void *t1(void *a){
#ifdef CNT
 atomic_fetch_add(&x,1);
#endif
 pthread_mutex_lock(&A); pthread_mutex_lock(&B); pthread_mutex_unlock(&B); pthread_mutex_unlock(&A); return 0; }
void *t2(void *a){
#ifdef CNT
 atomic_fetch_add(&x,1);
#endif
 pthread_mutex_lock(&B); pthread_mutex_lock(&A); pthread_mutex_unlock(&A); pthread_mutex_unlock(&B); return 0; }
int main(){ pthread_t a,b;
 pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0);
 pthread_join(a,0); pthread_join(b,0); return 0; }
