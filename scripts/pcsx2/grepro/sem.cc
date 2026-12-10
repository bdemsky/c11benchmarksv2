// -g repro candidate: sem_post / sem_wait across two threads.
#include <semaphore.h>
#include <thread>
#include <cstdio>
static sem_t s;
int main()
{
	sem_init(&s, 0, 0);
	std::thread t([] { sem_wait(&s); });
	sem_post(&s);
	t.join();
	std::puts("ok");
	return 0;
}
