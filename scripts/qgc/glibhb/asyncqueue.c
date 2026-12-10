// Suspected false positive: hand-off through GLib's GAsyncQueue (uninstrumented,
// GMutex = atomic fast path + raw futex) gives no happens-before edge.
// Main writes a heap struct and pushes it; the worker pops it and reads it.
// Correct by GLib's documented semantics (push/pop are a mutex hand-off).
#include <glib.h>
#include <pthread.h>
#include <stdio.h>
struct item { int a, b; };
static GAsyncQueue *q;
static void *worker(void *p) {
	struct item *it = g_async_queue_pop(q);
	printf("%d\n", it->a + it->b);
	g_free(it);
	return NULL;
}
int main(void) {
	q = g_async_queue_new();
	pthread_t t; pthread_create(&t, NULL, worker, NULL);
	struct item *it = g_new(struct item, 1);
	it->a = 1; it->b = 2;
	g_async_queue_push(q, it);
	pthread_join(t, NULL);
	return 0;
}
