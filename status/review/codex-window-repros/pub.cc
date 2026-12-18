#include <atomic>
#include <pthread.h>

struct Chunk {
    Chunk* next = nullptr;
    size_t count = 0;
};
static Chunk head;

static void* produce(void*) {
    auto chunk = new Chunk();
    std::atomic_ref(head.next).store(chunk, std::memory_order_release);
    std::atomic_ref(chunk->count).store(1, std::memory_order_release);
    return nullptr;
}

int main() {
    pthread_t t;
    pthread_create(&t, nullptr, produce, nullptr);
    auto p = std::atomic_ref(head.next).load(ORDER);
    if (p)
        (void)std::atomic_ref(p->count).load(std::memory_order_acquire);
    pthread_join(t, nullptr);
    delete head.next;
}
