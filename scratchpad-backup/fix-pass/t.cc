#include <atomic>
struct S { std::atomic<int> a; std::atomic<long> b; int c; S():a(0),b(5),c(3){} };
S *mk(){ return new S(); }
void reinit(S*s){ new (s) S(); }
void ai(std::atomic<int>*p){ std::atomic_init(p, 4); }
struct T { std::atomic<bool> f{false}; std::atomic<void*> p{nullptr}; };
T *mk2(){ return new T; }
