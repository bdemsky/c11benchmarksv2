#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <sched.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/personality.h>
#include <sys/syscall.h>
#include <sys/file.h>
#include <signal.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){
 atomic_store_explicit(&x,0,memory_order_relaxed);
 int leak = 0;
 const char *P=getenv("P");
 if (P[0]=='s') { leak = sched_getscheduler(0)==SCHED_IDLE; struct sched_param sp={0}; sched_setscheduler(0,SCHED_IDLE,&sp); }
 if (P[0]=='i') { long io=syscall(SYS_ioprio_get,1,0); leak = io==((3<<13)|0); syscall(SYS_ioprio_set,1,0,(3<<13)); }
 if (P[0]=='p') { int pe=personality(0xffffffff); leak = (pe & ADDR_NO_RANDOMIZE)==0 ? 0 : 0; leak = (pe & UNAME26)!=0; personality(pe|UNAME26); }
 if (P[0]=='g') { leak = getpgid(0)==getpid(); setpgid(0,0); }
 if (P[0]=='a') { stack_t ss; sigaltstack(0,&ss); leak = !(ss.ss_flags & SS_DISABLE); static char st[65536]; ss.ss_sp=st; ss.ss_size=sizeof st; ss.ss_flags=0; sigaltstack(&ss,0);}
 if (P[0]=='k') { int fd=open("/tmp/claude-1000/aif/lk", O_RDWR|O_CREAT, 0600); pid_t c=fork(); if(c==0){ int f2=open("/tmp/claude-1000/aif/lk",O_RDWR); struct flock fl={F_WRLCK,SEEK_SET,0,0}; _exit(fcntl(f2,F_SETLK,&fl)==0?0:1);} int st; waitpid(c,&st,0); leak = WEXITSTATUS(st)!=0; struct flock fl={F_WRLCK,SEEK_SET,0,0}; fcntl(fd,F_SETLK,&fl); }
 if (P[0]=='u') { mode_t m=umask(0); umask(m); leak = m==0; umask(0); }
 pthread_t th; pthread_create(&th,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(th,0);
 assert(!leak);
 return 0; }
