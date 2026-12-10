// EXPECT: -x1 => __VERIFIER_assert failed
// EXPECT: -g => TruSt: buggy executions: 1
// __VERIFIER_assert as the program's first model call: it dereferenced
// the model before anything had created it (segfault).
int main(){ __VERIFIER_assert(0); return 0; }
