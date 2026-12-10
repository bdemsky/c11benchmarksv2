import sys
p=sys.argv[1]+'/datarace.cc'; s=open(p).read()
a='''			if (basetable != NULL)
				memset(&basetable->array[a & MASK16BIT], 0, (chunkend - a) * sizeof(uint64_t));'''
b='''			if (basetable != NULL) {
				/* not memset: ours race-checks its arguments */
				uint64_t *p = &basetable->array[a & MASK16BIT];
				size_t k = chunkend - a;
				if (((uintptr_t)real_memset) > 1)
					real_memset(p, 0, k * sizeof(uint64_t));
				else
					for (size_t i = 0;i < k;i++)
						((volatile uint64_t *)p)[i] = 0;
			}'''
assert s.count(a)==1; s=s.replace(a,b)
if '"mymemory.h"' not in s:
    s=s.replace('#include "datarace.h"\n','#include "datarace.h"\n#include "mymemory.h"\n',1)
open(p,'w').write(s)
