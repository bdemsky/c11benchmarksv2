import sys
R=sys.argv[1]
p=R+'/threads.cc'; s=open(p).read()
a='''	pthread_attr_t attr;
	if (pthread_getattr_np(pthread_self(), &attr) == 0) {
		void *addr;
		size_t size;
		if (pthread_attr_getstack(&attr, &addr, &size) == 0)
			resetShadowRange(addr, size);
		pthread_attr_destroy(&attr);
	}
	static size_t tlssize = (size_t)-1;'''
b='''	/* The thread was created with default attributes: glibc maps a block
	 * of the default stack size whose top holds the static TLS and the
	 * thread descriptor (at the thread pointer).  pthread_getattr_np would
	 * allocate through our malloc and free through libc's. */
	static size_t stacksize = 0;
	if (stacksize == 0) {
		pthread_attr_t attr;
		size_t sz = 0;
		if (pthread_getattr_default_np(&attr) == 0) {
			pthread_attr_getstacksize(&attr, &sz);
			pthread_attr_destroy(&attr);
		}
		stacksize = sz > 2 * 4096 ? sz : 2 * 4096;
	}
	uintptr_t tp = get_tls_addr();
	resetShadowRange((void *)(tp - stacksize + 4096), stacksize - 4096);
	static size_t tlssize = (size_t)-1;'''
assert s.count(a)==1; s=s.replace(a,b)
s=s.replace('		resetShadowRange((void *)(get_tls_addr() - tlssize), tlssize);\n','')
open(p,'w').write(s)
