// CDSPass replaced llvm.memcpy.inline / llvm.memset.inline with calls to
// memcpy / memset.  A program-defined memcpy built from
// __builtin_memcpy_inline (as ClickHouse's is) then called itself until the
// stack overflowed.  The intrinsics now stay inline, preceded by
// cds_loadN/cds_storeN calls for their range (a loop for long ones).
// CFLAGS: -O2 -fno-builtin
// EXPECT: -x3 => Number of buggy executions: 0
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
	__builtin_memcpy_inline(dst, src, 16);
	__builtin_memcpy_inline(dst + n - 16, src + n - 16, 16);
	for (size_t i = 16; i + 16 < n; i += 16) __builtin_memcpy_inline(dst + i, src + i, 16);
	return d;
}
struct Big { char b[40]; };
static char big[300];
int main() {
	Big a{}, b{};
	a.b[3] = 7;
	std::thread t([&] { volatile size_t n = sizeof a; memcpy(&b, &a, n); });
	t.join();
	__builtin_memset_inline(big, 1, sizeof big);
	printf("copied %d\n", b.b[3] + big[299] - 1);
}
