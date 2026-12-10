// two readers, one writer writing 'a' then 'b'. V=0: assert reader 1 gets 'a' (fails when reader 2 reads first).
// V=1: no assertion, count executions. V=2: assert reader 2 gets 'a'.
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
int p[2];
char got[2];
void *rd(void *a) { long i = (long)a; assert(read(p[0], &got[i], 1) == 1);
#if V == 0
	if (i == 0) assert(got[0] == 'a');
#elif V == 2
	if (i == 1) assert(got[1] == 'a');
#endif
	return 0; }
void *wr(void *a) { write(p[1], "a", 1); write(p[1], "b", 1); return 0; }
int main() {
	pthread_t r1, r2, w;
	pipe(p);
	pthread_create(&r1, 0, rd, (void*)0); pthread_create(&r2, 0, rd, (void*)1); pthread_create(&w, 0, wr, 0);
	pthread_join(r1, 0); pthread_join(r2, 0); pthread_join(w, 0);
	assert(got[0] != got[1]);
	return 0;
}
