#include <stdio.h>
volatile int *a = 0, *b = 0;
void f (int i) { volatile int x = 5; if (i == 0) b = &x; else f (i - 1); }
int main () { volatile int y = 7; a = &y; f (100); printf("a=%p b=%p\n", (void*)a, (void*)b); return b > a ? 0 : 1; }
