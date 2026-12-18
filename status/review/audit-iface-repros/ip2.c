#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <sched.h>
#include <sys/time.h>
#include <sys/prctl.h>
#include <sys/eventfd.h>
atomic_int x, y;
static int prefd = -1, efd=-1;
__attribute__((constructor)) static void init(void){ prefd = open("/etc/passwd", O_RDONLY); efd = eventfd(0, 0); }
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){
 if (getenv("IP2_MARK")) atomic_store(&y,100); setenv("IP2_MARK","1",1);
 if (lseek(prefd,0,SEEK_CUR)!=0) atomic_store(&y,200); char b[16]; read(prefd,b,16);
 { struct itimerval it; getitimer(ITIMER_REAL,&it); if (it.it_value.tv_sec) atomic_store(&y,300); if (getenv("TIMER")) { it.it_value.tv_sec=1000; setitimer(ITIMER_REAL,&it,0);} }
 int fl=fcntl(1,F_GETFL); if (fl & O_APPEND) atomic_store(&y,400); fcntl(1,F_SETFL,fl|O_APPEND);
 cpu_set_t cs; sched_getaffinity(0,sizeof cs,&cs); if (CPU_COUNT(&cs)==1) atomic_store(&y,500); CPU_ZERO(&cs); CPU_SET(0,&cs); sched_setaffinity(0,sizeof cs,&cs);
 uint64_t ev=0; int fl2=fcntl(efd,F_GETFL); fcntl(efd,F_SETFL,fl2|O_NONBLOCK); if (read(efd,&ev,8)==8) atomic_store(&y,700); ev=5; write(efd,&ev,8);
 int nice0 = getpriority(0,0); if (nice0>=5) atomic_store(&y,800); setpriority(0,0,nice0+5);
 pthread_t th; pthread_create(&th,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(th,0);
 int yy=atomic_load(&y); if (yy>=100) { fprintf(stderr,"LEAK y=%d\n",yy); abort(); }
 return 0; }
