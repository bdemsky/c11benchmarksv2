// same with futex wait with timeout on another word
#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint fw; atomic_int stop;
void *w(void *a){ struct timespec ts = {0,1000000};
  while (!atomic_load(&stop)) syscall(SYS_futex,&fw,FUTEX_WAIT_PRIVATE,0,&ts,0,0);
  return 0; }
int main(){ pthread_t a; pthread_create(&a,0,w,0);
  atomic_store(&stop,1); pthread_join(a,0); return 0; }
