import sys
R=sys.argv[1]
def edit(p, pairs):
    p=R+'/'+p; s=open(p).read()
    for a,b in pairs:
        assert s.count(a)==1,(p,a)
        s=s.replace(a,b)
    open(p,'w').write(s)
edit('datarace.h',[('void resetShadow(const void *location, size_t n);','''void resetShadow(const void *location, size_t n);
/** Forget all accesses to [location, location+n): the memory is reused for a
 *  new object (a new thread's stack or TLS).  Fast for large ranges. */
void resetShadowRange(const void *location, size_t n);''')])
edit('datarace.cc',[('''bool hasNonAtomicStore(const void *address) {''','''void resetShadowRange(const void *address, size_t n) {
	uintptr_t a = (uintptr_t)address, end = a + n;
	while (a < end) {
		uintptr_t chunkend = (a | MASK16BIT) + 1;
		if (chunkend > end || chunkend == 0)
			chunkend = end;
		struct ShadowTable *currtable = root;
#if BIT48
		currtable = (struct ShadowTable *) currtable->array[(a >> 32) & MASK16BIT];
#endif
		if (currtable != NULL) {
			struct ShadowBaseTable *basetable =
				(struct ShadowBaseTable *)currtable->array[(a >> 16) & MASK16BIT];
			if (basetable != NULL)
				memset(&basetable->array[a & MASK16BIT], 0, (chunkend - a) * sizeof(uint64_t));
		}
		a = chunkend;
	}
}

bool hasNonAtomicStore(const void *address) {''')])
edit('threads.cc',[('''void thread_startup()
{
	Thread * curr_thread = thread_current();''','''#ifdef TLS
/** Bounds of the main program's static TLS block in this thread (x86-64:
 *  the executable's block ends at the thread pointer). */
static int find_exe_tls(struct dl_phdr_info *info, size_t, void *data)
{
	size_t *sz = (size_t *)data;
	for (int i = 0;i < info->dlpi_phnum;i++)
		if (info->dlpi_phdr[i].p_type == PT_TLS) {
			size_t al = info->dlpi_phdr[i].p_align ? info->dlpi_phdr[i].p_align : 1;
			sz[0] = (info->dlpi_phdr[i].p_memsz + al - 1) / al * al;
		}
	return 1;	/* only the first object: the executable */
}
#endif

/** A new thread runs on memory (stack, TLS) that a finished thread may have
 *  used: forget that thread's accesses, or the race detector would report
 *  races between unrelated objects (ThreadSanitizer does the same). */
static void reset_thread_shadow(Thread *curr_thread)
{
#ifdef TLS
	pthread_attr_t attr;
	if (pthread_getattr_np(pthread_self(), &attr) == 0) {
		void *addr;
		size_t size;
		if (pthread_attr_getstack(&attr, &addr, &size) == 0)
			resetShadowRange(addr, size);
		pthread_attr_destroy(&attr);
	}
	static size_t tlssize = (size_t)-1;
	if (tlssize == (size_t)-1) {
		size_t sz[1] = { 0 };
		dl_iterate_phdr(find_exe_tls, sz);
		tlssize = sz[0];
	}
	if (tlssize)
		resetShadowRange((void *)(get_tls_addr() - tlssize), tlssize);
#else
	(void)curr_thread;
#endif
}

void thread_startup()
{
	Thread * curr_thread = thread_current();
	reset_thread_shadow(curr_thread);'''),
('#include <dlfcn.h>\n','#include <dlfcn.h>\n#include <link.h>\n#include <pthread.h>\n#include "datarace.h"\n')])
