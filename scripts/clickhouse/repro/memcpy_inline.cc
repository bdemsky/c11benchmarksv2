// T1 reproducer (ClickHouse): a program-provided memcpy built from
// __builtin_memcpy_inline (as ClickHouse's llvm-libc memcpy is).  Compiled with
// CDSPass, the inline copy becomes a call (to memcpy or an instrumentation
// helper that calls memcpy), so memcpy recurses until the stack overflows.
#include <cstddef>
#include <cstdio>
#include <thread>
extern "C" void *memcpy(void *__restrict d, const void *__restrict s, size_t n) {
  char *dst = (char *)d;
  const char *src = (const char *)s;
  if (n < 16) {
    for (size_t i = 0; i < n; ++i) dst[i] = src[i];
    return d;
  }
  // head_tail with 16-byte blocks
  __builtin_memcpy_inline(dst, src, 16);
  __builtin_memcpy_inline(dst + n - 16, src + n - 16, 16);
  for (size_t i = 16; i + 16 < n; i += 16) __builtin_memcpy_inline(dst + i, src + i, 16);
  return d;
}
struct Big { char b[40]; };
int main() {
  Big a{}, b{};
  a.b[3] = 7;
  std::thread t([&] { volatile size_t n = sizeof a; memcpy(&b, &a, n); });
  t.join();
  printf("%d\n", b.b[3]);
}
