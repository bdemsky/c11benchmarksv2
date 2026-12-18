#include <atomic>
#include <pthread.h>
#include <new>
struct Obj {int x; Obj(): x(42) {}};
alignas(Obj) unsigned char mem[sizeof(Obj)];
std::atomic<Obj*> published;
void *writer(void*) {
 auto o=new (mem) Obj;
 published.store(o,std::memory_order_release);
 return nullptr;
}
int main(){
 pthread_t t; pthread_create(&t,nullptr,writer,nullptr);
 if(auto p=published.load(ORDER))
   (void)std::atomic_ref<int>(p->x).load(std::memory_order_relaxed);
 pthread_join(t,nullptr);
}
