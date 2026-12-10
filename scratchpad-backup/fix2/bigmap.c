#include <pthread.h>
#include <stdatomic.h>
#include <sys/mman.h>
void *t(void*a){return 0;}
int main(){ pthread_t th; pthread_create(&th,0,t,0); pthread_join(th,0);
 for(int i=0;i<1000;i++){ char *p=mmap(0,1UL<<30,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_NORESERVE,-1,0);
   atomic_store((atomic_int*)(p+ (i%7)*4096*1000), i); madvise(p,1UL<<30,MADV_DONTNEED); munmap(p,1UL<<30);} return 0;}
