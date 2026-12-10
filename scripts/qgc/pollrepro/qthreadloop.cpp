// A QThread running an event loop (QThread::exec, the default run()) and a
// main thread that stops it: the shape of every Qt worker thread.
// Natively prints "done". Under C11Tester the worker sleeps in the event
// dispatcher's poll()/ppoll() and the main thread never runs again.
#include <QCoreApplication>
#include <QThread>
#include <cstdio>
int main(int argc, char **argv) {
	QCoreApplication app(argc, argv);
	QThread t;
	t.start();
	QThread::msleep(1);
	t.quit();
	t.wait();
	printf("done\n");
	return 0;
}
