/* LD_PRELOAD stand-in for the missing pthread_mutex_destroy interception in
 * libmodel: libmodel's pthread_mutex_init never initializes the native
 * pthread_mutex_t, so glibc's destroy may see garbage and return EBUSY
 * (gtest then aborts).  Mutexes are modelled by libmodel; nothing to free. */
#include <pthread.h>
int pthread_mutex_destroy(pthread_mutex_t *m) { (void)m; return 0; }
