/* -m bounds memory in every execution.  checkfree, the sequence number at
 * which collectActions next runs, lives in the ModelChecker, which is in
 * memory shared across executions; it was never reset, so only the first
 * execution collected and later ones kept all their actions (this loop
 * reached about 470 MB in execution 2 instead of 45 MB). */
// EXPECT: -x3 -m 1000 -f 10000 => Number of buggy executions: 0
#include <stdatomic.h>
#include <stdio.h>
#include <string.h>
#include <assert.h>
atomic_int g;
static long rss_kb(void) {
  FILE *f = fopen("/proc/self/status", "r"); char line[256]; long kb = -1;
  while (f && fgets(line, sizeof line, f))
    if (!strncmp(line, "VmRSS:", 6)) sscanf(line + 6, "%ld", &kb);
  if (f) fclose(f);
  return kb;
}
int main(void) {
  for (long i = 0; i < 500000; i++) {
    atomic_store_explicit(&g, (int)i, memory_order_relaxed);
    (void)atomic_load_explicit(&g, memory_order_relaxed);
  }
  long kb = rss_kb();
  assert(kb > 0 && kb < 200000);
  return 0;
}
