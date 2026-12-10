#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
#define N 64
atomic_int arr[N];
int plain[N];
void *thr(void *a){ plain[3] = 9; return 0; }
__attribute__((noinline)) void reinit(atomic_int *p, int n){ for (int i=0;i<n;i++) atomic_init(&p[i], i+100); }
__attribute__((noinline)) void fill(int *p, int n){ for (int i=0;i<n;i++) p[i] = i; }
int main(){
  pthread_t t;
  atomic_store(&arr[5], 1);
  pthread_create(&t,0,thr,0);
  reinit(arr, N);
  fill(plain, N);   /* races with thr */
  int v = atomic_load(&arr[5]);
  printf("v=%d\n", v);
  assert(v==105);
  pthread_join(t,0);
  return 0;
}
