#include <stdatomic.h>
struct S { atomic_int a; int b; };
void init(struct S *p){ atomic_init(&p->a, 0); p->b = 1; }
void init2(atomic_int *p){ atomic_init(p, 0);}
void init3(int *p){ *p=0;}
