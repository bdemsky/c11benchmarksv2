/* Workaround for tool problem T2 (repro/mmap_reuse.cc): C11Tester keeps the
 * model state of an unmapped region, so a later mmap at the same address
 * reads stale atomic values instead of zeros.  This preload makes munmap a
 * no-op (the region leaks), so the kernel never hands the same address out
 * again within one process.  Only PLT calls are affected (glibc malloc's
 * internal munmap is not). */
#include <stddef.h>
int munmap(void *addr, size_t len) { (void)addr; (void)len; return 0; }
