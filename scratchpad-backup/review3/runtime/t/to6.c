// polling loop that checks a mutex-protected flag and sleeps
#include <pthread.h>
#include <unistd.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int done;
void *t(void *a){ for (;;) { pthread_mutex_lock(&m); int d = done; pthread_mutex_unlock(&m); if (d) break; usleep(1000); } return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0); pthread_mutex_lock(&m); done = 1; pthread_mutex_unlock(&m); pthread_join(p,0); return 0; }
