/* compiled WITHOUT CDSPass: stands for V8's generated code (builtins, interpreter, JIT) */
void native_store(int *p, int v) { *(volatile int *)p = v; }
