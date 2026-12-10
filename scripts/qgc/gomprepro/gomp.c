/* C11Tester repro: any binary that loads libgomp crashes at startup.
   libgomp's constructor calls pthread_getaffinity_np(pthread_self(), ...);
   libmodel's pthread_self() returns a small thread id, which glibc then
   dereferences as a struct pthread *. */
#include <stdio.h>
int main(void) { printf("hello\n"); return 0; }
