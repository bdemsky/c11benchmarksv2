#include <stdatomic.h>
#include <stdlib.h>
struct node { _Atomic(struct node *) next; atomic_long cnt; atomic_bool b; _Atomic short s; int plain; };
struct node *mk(struct node *n) {
	struct node *p = malloc(sizeof *p);
	atomic_init(&p->next, n);
	atomic_init(&p->cnt, 7);
	atomic_init(&p->b, 1);
	atomic_init(&p->s, 3);
	p->plain = 4;
	return p;
}
void cp(struct node *a, struct node *b) { *a = *b; }
/* GNU builtins on a plain int */
void init(int *p) { *p = 5; }
int get(int *p) { return __atomic_load_n(p, __ATOMIC_ACQUIRE); }
