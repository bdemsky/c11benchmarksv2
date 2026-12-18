#define NDEBUG
#include <new>
#include <library/cpp/threading/chunk_queue/queue.h>
#include <pthread.h>
#include <sched.h>
#undef NDEBUG
#include <cassert>
NThreading::TOneOneQueue<int,64> q;
int main() {
  pthread_t w; pthread_create(&w,0,[](void*)->void*{for(int i=0;i<32;i++) q.Enqueue(i); return nullptr;},0);
  int n;
  for(int i=0;i<32;i++){while(!q.Dequeue(n)) sched_yield(); assert(n==i);}
  pthread_join(w,0);
}
