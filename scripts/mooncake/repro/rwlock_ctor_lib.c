/* Uninstrumented shared library (like libgnutls) whose constructor takes and
 * releases a statically initialized rwlock. */
#include <pthread.h>
static pthread_rwlock_t lk = PTHREAD_RWLOCK_INITIALIZER;
int lib_value;
__attribute__((constructor)) static void lib_init(void) {
  pthread_rwlock_wrlock(&lk); lib_value = 1; pthread_rwlock_unlock(&lk);
  pthread_rwlock_rdlock(&lk); pthread_rwlock_unlock(&lk);
  pthread_rwlock_wrlock(&lk); lib_value = 2; pthread_rwlock_unlock(&lk);
}
