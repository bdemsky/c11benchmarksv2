/* Workaround for T6 (status/mooncake.md): glibc's
 * PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP (used by gnulib in
 * libgnutls, loaded via libcurl) stores __flags = 2 at byte offset 48, which
 * libmodel's pthread_rwlock_* use as the lock-state word.  On the first lock
 * operation seen for an address whose state word is 2, reset it to 0, then
 * forward to the next definition (libmodel).  LD_PRELOAD before libmodel. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <stdint.h>
#define MAXL 4096
static void *seen[MAXL];
static int nseen;
static void fix(pthread_rwlock_t *rw) {
  for (int i = 0; i < nseen; i++) if (seen[i] == rw) return;
  if (nseen < MAXL) seen[nseen++] = rw;
  uint32_t *w = (uint32_t *)((char *)rw + 48);
  if (*w == 2) *w = 0;
}
#define WRAP(name)                                                        \
  int name(pthread_rwlock_t *rw) {                                        \
    static int (*real)(pthread_rwlock_t *);                               \
    if (!real) real = (int (*)(pthread_rwlock_t *))dlsym(RTLD_NEXT, #name); \
    fix(rw);                                                              \
    return real(rw);                                                      \
  }
WRAP(pthread_rwlock_rdlock)
WRAP(pthread_rwlock_wrlock)
WRAP(pthread_rwlock_tryrdlock)
WRAP(pthread_rwlock_trywrlock)
