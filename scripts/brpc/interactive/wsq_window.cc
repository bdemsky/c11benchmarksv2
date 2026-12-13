// Interactive-pilot harness: brpc's bthread::WorkStealingQueue (header only)
// without libbrpc, so no brpc/bvar static init runs before main.  The test
// binary's prefix (bvar's std::shared_ptr release: a 64-bit load of two
// 32-bit counts) makes every window refuse ("atomic accesses of mixed sizes").
//   owner: push(1); push(2); pop(); pop()      stealers (2): steal() once each
// Checks: every value is taken exactly once.
// Build (container): bin/c++ --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -std=c++17 -O1 -g \
//   -mllvm -cds-func-events=user -I src/brpc/src wsq_window.cc -o wsq_window -lpthread
#define BUTIL_LOGGING_H_   // logging is only used by init()'s error paths
#include <iostream>
#define LOG(sev) std::cerr
#include "bthread/work_stealing_queue.h"
#include <pthread.h>
#include <assert.h>

static bthread::WorkStealingQueue<long> q;
static long got[2][2];   // [stealer][0]=ok, [1]=value

static void* stealer(void* a) {
    long i = (long)a, v = 0;
    if (q.steal(&v)) { got[i][0] = 1; got[i][1] = v; }
    return nullptr;
}

int main() {
    q.init(2);
    pthread_t t[2];
    for (long i = 0; i < 2; ++i) pthread_create(&t[i], nullptr, stealer, (void*)i);
    q.push(1);
    q.push(2);
    long seen[3] = {0, 0, 0}, v;
    if (q.pop(&v)) seen[v]++;
    if (q.pop(&v)) seen[v]++;
    for (int i = 0; i < 2; ++i) pthread_join(t[i], nullptr);
    for (int i = 0; i < 2; ++i) if (got[i][0]) seen[got[i][1]]++;
    assert(seen[1] == 1 && seen[2] == 1);   // nothing lost, nothing taken twice
    return 0;
}
