/* Single-threaded loop that reads a volatile bound: no concurrency at all. */
#include <stdio.h>
volatile int n = 100000;
int main(void) {
	long s = 0;
	for (int i = 0; i < n; i++) s += i;
	printf("sum %ld\n", s);
	return 0;
}
