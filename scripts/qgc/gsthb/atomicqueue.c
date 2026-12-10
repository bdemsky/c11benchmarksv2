// Hand-off through GStreamer's lock-free GstAtomicQueue (inline g_atomic_* in
// libgstreamer; GstBus queues its messages in one).  The worker writes a heap
// struct and pushes it; main pops it (polling) and reads it.  Correct by
// GstAtomicQueue's semantics.  Against an uninstrumented libgstreamer the model
// sees no happens-before edge: expect race reports on it->a/it->b.
#include <gst/gst.h>
#include <pthread.h>
#include <stdio.h>
#include <sched.h>
struct item { int a, b; };
static GstAtomicQueue *q;
static void *worker(void *p) {
	struct item *it = g_new(struct item, 1);
	it->a = 1; it->b = 2;
	gst_atomic_queue_push(q, it);
	return NULL;
}
int main(int argc, char **argv) {
	q = gst_atomic_queue_new(4);
	pthread_t t; pthread_create(&t, NULL, worker, NULL);
	struct item *it;
	while (!(it = gst_atomic_queue_pop(q)))
		sched_yield();
	printf("%d\n", it->a + it->b);
	g_free(it);
	pthread_join(t, NULL);
	gst_atomic_queue_unref(q);
	return 0;
}
