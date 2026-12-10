int g;
__attribute__((naked)) int f(int x) { __asm__("movl %edi, %eax\n\tret"); }
__attribute__((naked)) void h(void) { __asm__("ret"); }
