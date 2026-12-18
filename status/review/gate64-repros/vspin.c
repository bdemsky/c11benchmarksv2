#include <pthread.h>
#include <stdio.h>
volatile int flag; int data;
void *t(void *a){ data=42; flag=1; return 0; }
int main(){ pthread_t th; pthread_create(&th,0,t,0); while(!flag); printf("data=%d\n",data); pthread_join(th,0); return 0; }
