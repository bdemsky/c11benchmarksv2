/* T10 (QGroundControl with instrumented GLib/GStreamer): SIGFPE in
 * Fuzzer::selectWrite, random() % 0.  An atomic access of one width marks
 * every byte it covers atomic in the race shadow, but the model records
 * the write only at its own address: a later atomic load at an address
 * inside it (here the upper half of an 8-byte atomic) found "no plain
 * store", so nothing was converted, and no write at that address, so its
 * candidate set was empty.  Such a location's current contents are now
 * converted into a store, as for a plain store. */
// EXPECT: -x 50 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <assert.h>
union U { _Atomic uint64_t w; _Atomic uint32_t h[2]; } u, v;
void *t(void *a){ atomic_store(&u.w, 0x100000002ULL); atomic_store(&v.w, 0x500000006ULL); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0); pthread_join(a,0);
  assert(atomic_load(&u.h[1]) == 1);
  assert(atomic_fetch_add(&v.h[1], 1) == 5);
  assert(atomic_load(&v.h[1]) == 6);
  return 0; }
