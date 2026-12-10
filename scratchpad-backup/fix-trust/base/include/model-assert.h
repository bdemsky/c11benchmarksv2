#ifndef __MODEL_ASSERT_H__
#define __MODEL_ASSERT_H__

#if __cplusplus
extern "C" {
#else
#include <stdbool.h>
#endif

void model_assert(bool expr, const char *file, int line);
#define MODEL_ASSERT(expr) model_assert((expr), __FILE__, __LINE__)
/** Discard executions in which expr is false (GenMC's __VERIFIER_assume). */
void model_assume(bool expr);
void cds_assume(int cond, const char *position);

#if __cplusplus
}
#endif

#endif	/* __MODEL_ASSERT_H__ */
