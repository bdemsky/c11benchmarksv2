// Minimal check: two QThreads contend on a QMutex and hand off via QWaitCondition.
#include <QCoreApplication>
#include <QThread>
#include <QMutex>
#include <QWaitCondition>
#include <cstdio>
static QMutex m; static QWaitCondition cv; static int turn = 0; static int counter = 0;
class W : public QThread { public: int id; W(int i):id(i){} void run() override {
  for (int k = 0; k < 3; k++) { QMutexLocker l(&m); while (turn != id) cv.wait(&m); counter++; turn = 1 - id; cv.wakeAll(); } } };
int main(int argc, char **argv) {
  W a(0), b(1); a.start(); b.start(); a.wait(); b.wait();
  printf("counter=%d\n", counter); return counter == 6 ? 0 : 1; }
