int foo(int x){ return __atomic_load_n(&x, __ATOMIC_ACQUIRE);}
struct A { void bar(){ y.load(std::memory_order_acquire);} };
