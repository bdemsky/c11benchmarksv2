#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/random.h>
#include <signal.h>
#include <sys/resource.h>
#include <sys/prctl.h>
atomic_int x, y;
static int counter;           /* plain global: must rewind */
static char *big;
static __thread int tl;
static volatile sig_atomic_t got;
static void h(int s){ got++; }
void *t(void *a){ tl++; atomic_store_explicit(&x,1+tl,memory_order_relaxed); atomic_fetch_add_explicit(&y,1,memory_order_relaxed); return 0;}
int main(){
 counter++;
 char nm[32]; prctl(PR_GET_NAME, nm); if (strcmp(nm,"ip1")!=0) atomic_store(&y, 100);
 prctl(PR_SET_NAME, "changed");
 struct rlimit rl; getrlimit(RLIMIT_STACK,&rl); if (rl.rlim_cur==1234567) atomic_store(&y,200); rl.rlim_cur=1234567; setrlimit(RLIMIT_STACK,&rl);
 if (signal(SIGUSR1,h)!=SIG_DFL) atomic_store(&y,300);
 int um = umask(077); if (um==077) atomic_store(&y,400);
 char cwd[256]; getcwd(cwd,sizeof cwd); if (strstr(cwd,"/run")) atomic_store(&y, 500); chdir("run");
 void *m=mmap((void*)0x7e0000000000,1<<20,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_FIXED_NOREPLACE,-1,0);
 if (m==MAP_FAILED) atomic_store(&y,600);
 big = malloc(1<<24); memset(big, counter, 1<<24);
 int fd=open("ipfile",O_RDWR|O_CREAT,0600); int n=lseek(fd,0,SEEK_END); 
 int p[2]; pipe(p); if (p[0]!=fd+1) atomic_store(&y,700);
 pthread_t th[2]; for(int i=0;i<2;i++) pthread_create(&th[i],0,t,0);
 int v=atomic_load_explicit(&x,memory_order_relaxed);
 for(int i=0;i<2;i++) pthread_join(th[i],0);
 if (counter!=1) atomic_store(&y, 800);
 sigset_t ss; sigprocmask(SIG_BLOCK,0,&ss); if (sigismember(&ss,SIGUSR2)) atomic_store(&y,900); sigaddset(&ss,SIGUSR2); sigprocmask(SIG_BLOCK,&ss,0);
 int yy=atomic_load(&y); if (yy>=100) { fprintf(stderr,"LEAK y=%d\n",yy); abort(); }
 return 0; }
