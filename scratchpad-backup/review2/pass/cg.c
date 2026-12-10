/* spin loop whose backedge is a computed goto: clang crashes in CDSModulePass */
#include <stdatomic.h>
atomic_int x;
void *t(void *arg) {
	static void *tbl[] = { &&again, &&done };
again:
	goto *tbl[atomic_load(&x) & 1];
done:
	return 0; }
