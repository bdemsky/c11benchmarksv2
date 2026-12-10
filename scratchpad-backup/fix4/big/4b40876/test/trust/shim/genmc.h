/* C11Tester shim for the subset of GenMC's genmc.h used by its tests.
 * The functions are implemented in libmodel. */
#ifndef C11TESTER_GENMC_SHIM_H
#define C11TESTER_GENMC_SHIM_H
#ifdef __cplusplus
extern "C" {
#endif
void __VERIFIER_assume(int cond);
void __VERIFIER_assert(int cond);
void __VERIFIER_error(void);
#ifdef __cplusplus
}
#endif
#endif
