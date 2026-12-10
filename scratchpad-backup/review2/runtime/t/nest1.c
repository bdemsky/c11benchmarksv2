#include <pthread.h>
#include <stdatomic.h>
atomic_int a, b;
void *t1(void *x){
	for (;;) {
		if (atomic_load(&a)) break;
		while (!atomic_load(&b)) ;
	}
	return 0; }
int main(){ pthread_t p;
	atomic_store(&b, 1);
	pthread_create(&p,0,t1,0);
	atomic_store(&a, 1);
	pthread_join(p,0); return 0; }
