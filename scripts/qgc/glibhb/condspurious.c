// Spurious g_cond_wait wakeups under libmodel (lib-next): the waiter does one
// g_cond_wait (no predicate loop, like gst-plugins-good rtpjitterbuffer's
// JBUF_WAIT_QUERY) on c1; another thread signals a *different* GCond c2 several
// times, then sets `ready` and signals c1.  GLib allows g_cond_wait to return
// spuriously; natively it practically never does here.  Prints "early" when the
// wait returned before `ready` was set.
#include <glib.h>
#include <pthread.h>
#include <stdio.h>
static GMutex m; static GCond c1, c2; static int ready, early;
static void *waiter(void *p) {
	g_mutex_lock(&m);
	if (!ready) { g_cond_wait(&c1, &m); if (!ready) early = 1; }
	g_mutex_unlock(&m);
	return NULL;
}
int main(void) {
	pthread_t t; pthread_create(&t, NULL, waiter, NULL);
	for (int i = 0; i < 5; i++) { g_mutex_lock(&m); g_cond_signal(&c2); g_mutex_unlock(&m); }
	g_mutex_lock(&m); ready = 1; g_cond_signal(&c1); g_mutex_unlock(&m);
	pthread_join(t, NULL);
	printf("%s\n", early ? "early" : "ok");
	return 0;
}
