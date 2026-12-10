// Same handoff as qtmutex.cpp but threads are std::thread (pthread_create /
// pthread_join, both intercepted); only QMutex/QWaitCondition are Qt.
#include <QMutex>
#include <QWaitCondition>
#include <thread>
#include <cstdio>
static QMutex m; static QWaitCondition cv; static int turn = 0; static int counter = 0;
static void run(int id) { for (int k = 0; k < 3; k++) { QMutexLocker l(&m); while (turn != id) cv.wait(&m); counter++; turn = 1 - id; cv.wakeAll(); } }
int main() { std::thread a(run, 0), b(run, 1); a.join(); b.join(); printf("counter=%d\n", counter); return counter == 6 ? 0 : 1; }
