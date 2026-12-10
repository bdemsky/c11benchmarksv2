#include <stdlib.h>
#include <pthread.h>
#include <stdatomic.h>
#include "cas5na.c"
int main(){ pthread_t t1,t2; pthread_create(&t1,NULL,thread_1,NULL); pthread_create(&t2,NULL,thread_2,NULL); return 0;}
