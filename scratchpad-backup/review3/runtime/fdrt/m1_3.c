// GLib-style loop: two workers queue a job (mutex-protected list count) and wake the loop's eventfd
#include <unistd.h>
#include <poll.h>
#include <sys/eventfd.h>
#include <sys/socket.h>
#include <pthread.h>
#include <stdint.h>
#include <assert.h>
int e, s[2]; pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int queued, done;
void *W(void*a){ pthread_mutex_lock(&m); queued++; pthread_mutex_unlock(&m); uint64_t one=1; write(e,&one,8); return 0; }
int main(){ pthread_t t,u; e=eventfd(0,EFD_NONBLOCK|EFD_CLOEXEC); socketpair(AF_UNIX,SOCK_STREAM,0,s);
  pthread_create(&t,0,W,0);
#ifdef TWO
  pthread_create(&u,0,W,0);
#endif
  int want =
#ifdef TWO
   2;
#else
   1;
#endif
  while (done < want) {
#ifdef MIXED
    struct pollfd pf[2]={{e,POLLIN,0},{s[0],POLLIN,0}}; int k=poll(pf,2,TMO);
#else
    struct pollfd pf[1]={{e,POLLIN,0}}; int k=poll(pf,1,TMO);
#endif
    if (k>0 && (pf[0].revents&POLLIN)) { uint64_t v; read(e,&v,8); }
    pthread_mutex_lock(&m); done+=queued; queued=0; pthread_mutex_unlock(&m);
  }
  pthread_join(t,0);
#ifdef TWO
  pthread_join(u,0);
#endif
  return 0; }
