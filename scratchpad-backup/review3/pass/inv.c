/* loop shapes around invertConstEntryLoop: compare plugin vs native output */
#include <stdio.h>
#include <stdatomic.h>
volatile int seq[64]; volatile int pos;
static int nxt(void) { return seq[pos++ & 63]; }
#define NI __attribute__((noinline))
NI int f1(void) { int ok = 0; while (!ok) ok = nxt(); return ok; }
NI int f2(void) { int ok = 0, last = -1; while (!ok) { last = pos; ok = nxt(); } return ok * 100 + last; }
NI int f3(void) { int ok = 0, prev = 7, cur = 9; while (ok != 3) { prev = cur; cur = nxt(); ok = cur; } return prev * 10 + cur; }
NI int f4(void) { int ok = 0, n = 0; while (!ok) { ok = nxt(); if (pos > 40) break; n = pos; } return ok + n; }
NI int f5(void) { int a = 0, b = 1; while (a < 2) { int t = nxt(); if (t == 9) return b; b = a; a = t; } return a * 10 + b; }
NI int f6(void) { int ok = 0; int r = 5; do { while (!ok) { ok = nxt(); r = ok + 1; } ok = 0; } while (pos < 20); return r; }
NI int f7(void) { unsigned char ok = 0; int k = 3; for (; ok < 2; ) { ok = (unsigned char)nxt(); k = ok ? pos : k; } return k; }
NI int f8(void) { int ok = 0, x = 11; while (ok == 0) { if (pos & 1) { ok = nxt(); x = 1; } else { ok = nxt() & 2; x = 2; } } return x + ok; }
int main(void) {
	for (int i = 0; i < 64; i++) seq[i] = (i * 7 + 3) % 5;
	int (*fs[])(void) = { f1, f2, f3, f4, f5, f6, f7, f8 };
	for (int k = 0; k < 8; k++) for (int s = 0; s < 6; s++) { pos = s * 3 + k; dprintf(2, "R%d ", fs[k]()); }
	dprintf(2, "\n"); return 0; }
