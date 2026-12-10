/* Raw futex syscall (as used by bthread ParkingLot/butex, folly, abseil...):
 * T1 waits while x==0, T2 sets x=1 and wakes.  Natively always terminates.
 * Under C11Tester the waiting model thread blocks the whole process in the
 * kernel when T1 is scheduled before T2's store. */
#include <linux/futex.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <sys/syscall.h>
#include <unistd.h>
static atomic_int x;
static void *t1(void *a) {
  while (atomic_load(&x) == 0)
    syscall(SYS_futex, &x, FUTEX_WAIT_PRIVATE, 0, NULL, NULL, 0);
  return 0;
}
static void *t2(void *a) {
  atomic_store(&x, 1);
  syscall(SYS_futex, &x, FUTEX_WAKE_PRIVATE, 1, NULL, NULL, 0);
  return 0;
}
int main() {
  pthread_t a, b;
  pthread_create(&a, 0, t1, 0); pthread_create(&b, 0, t2, 0);
  pthread_join(a, 0); pthread_join(b, 0);
  printf("done\n");
  return 0;
}
