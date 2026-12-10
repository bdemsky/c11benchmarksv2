/* Only links libcurl (-> libgnutls.so.30); no curl call is needed. */
#include <pthread.h>
#include <stdio.h>
#include <curl/curl.h>
static void *thr(void *a) { return a; }
int main(void) {
  pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
  printf("ok %p\n", (void *)&curl_easy_init);
  return 0;
}
