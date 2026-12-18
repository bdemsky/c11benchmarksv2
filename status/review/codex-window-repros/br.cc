#include <bthread/execution_queue.h>
#include <cassert>
#include <thread>
struct Inline : bthread::Executor {
  int submit(void* (*fn)(void*),void* args) override {fn(args);return 0;}
};
int consume(void*, bthread::TaskIterator<unsigned>& it){for(;it;++it){}return 0;}
int main(){
  Inline executor;
  bthread::ExecutionQueueOptions opts;
  opts.executor=&executor;
  bthread::ExecutionQueueId<unsigned> id;
  assert(!bthread::execution_queue_start(&id,&opts,consume,nullptr));
  std::thread w([&]{assert(!bthread::execution_queue_stop(id));});
  assert(!bthread::execution_queue_join(id));
  w.join();
}
