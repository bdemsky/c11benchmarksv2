#include <time.h>
#include <stdio.h>
int main(void) { struct timespec ts = {0, 0}; int r = clock_settime(-1, &ts); printf("r=%d\n", r); return 0; }
