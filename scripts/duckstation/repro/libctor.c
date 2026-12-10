/* Uninstrumented shared library (like libgnutls.so.30): its constructor runs
 * before libmodel.so's own initialisation and takes a global rwlock for reading,
 * releases it, then takes it for writing. */
#include <pthread.h>
static pthread_rwlock_t lk = PTHREAD_RWLOCK_INITIALIZER;
int ctor_g;
__attribute__((constructor)) static void init(void) {
  pthread_rwlock_rdlock(&lk); int x = ctor_g; pthread_rwlock_unlock(&lk);
  pthread_rwlock_wrlock(&lk); ctor_g = x + 1; pthread_rwlock_unlock(&lk);
}
