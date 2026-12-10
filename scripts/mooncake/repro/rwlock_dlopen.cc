// Like rwlock_ctor.cc, but the library is dlopen()ed inside a model thread.
#include <cstdio>
#include <dlfcn.h>
#include <thread>
int main() {
  std::thread t([] {
    void *h = dlopen("./librwlock_ctor_lib.so", RTLD_NOW);
    printf("dlopen %p lib_value %d\n", h, h ? *(int *)dlsym(h, "lib_value") : -1);
  });
  t.join();
}
