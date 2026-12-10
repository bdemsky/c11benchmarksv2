#include <stdatomic.h>
int rd(_Atomic int __seg_gs *p) { return atomic_load(p); }
int rv(volatile int __seg_fs *p) { return *p; }
