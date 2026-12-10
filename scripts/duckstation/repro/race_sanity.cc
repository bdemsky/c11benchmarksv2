// sanity check: plain write/write race must be reported
#include <thread>
#include <cstdio>
int x;
int main() { std::thread t([] { x = 1; }); x = 2; t.join(); printf("%d\n", x); }
