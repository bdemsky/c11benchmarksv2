// Stub for the emulated guest memory manager (core/kernel/memory.cpp). pthread.cpp references
// its constructor only through Common::Singleton<MemoryManager>, on paths (thread creation)
// that the harness does not exercise. The class is redeclared here with only the members
// that need a definition, so that the stub does not depend on the memory manager's members.
#include <cstdio>
#include <cstdlib>
#include <string_view>
namespace Core {
class MemoryManager {
public:
    MemoryManager();
    ~MemoryManager();
    void NameVirtualRange(unsigned long, unsigned long, std::string_view);
};
MemoryManager::MemoryManager() {
    std::fprintf(stderr, "harness stub reached unexpectedly: MemoryManager::MemoryManager\n");
    std::abort();
}
MemoryManager::~MemoryManager() {}
void MemoryManager::NameVirtualRange(unsigned long, unsigned long, std::string_view) {
    std::fprintf(stderr, "harness stub reached unexpectedly: MemoryManager::NameVirtualRange\n");
    std::abort();
}
} // namespace Core
