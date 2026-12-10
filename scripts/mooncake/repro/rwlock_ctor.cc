// The program only links rwlock_ctor_lib.so (whose constructor uses a
// static rwlock) and starts one thread.
#include <cstdio>
#include <thread>
extern "C" int lib_value;
int main() { std::thread t([] {}); t.join(); printf("lib_value %d\n", lib_value); }
