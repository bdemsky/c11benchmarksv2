// Hand-off through a GstBus (what a streaming thread does with an element message,
// and what QGC's bus watches consume).  The worker fills a heap struct, posts an
// application message carrying the pointer; main pops the message (blocking) and
// reads the struct.  Correct by GstBus's semantics.
#include <gst/gst.h>
#include <pthread.h>
#include <stdio.h>
struct item { int a, b; };
static GstBus *bus;
static void *worker(void *p) {
	struct item *it = g_new(struct item, 1);
	it->a = 1; it->b = 2;
	GstStructure *s = gst_structure_new("item", "ptr", G_TYPE_POINTER, it, NULL);
	gst_bus_post(bus, gst_message_new_application(NULL, s));
	return NULL;
}
int main(int argc, char **argv) {
	gst_init(&argc, &argv);
	bus = gst_bus_new();
	pthread_t t; pthread_create(&t, NULL, worker, NULL);
	GstMessage *m = gst_bus_timed_pop(bus, GST_CLOCK_TIME_NONE);
	struct item *it;
	gst_structure_get(gst_message_get_structure(m), "ptr", G_TYPE_POINTER, &it, NULL);
	printf("%d\n", it->a + it->b);
	g_free(it);
	gst_message_unref(m);
	pthread_join(t, NULL);
	gst_object_unref(bus);
	return 0;
}
