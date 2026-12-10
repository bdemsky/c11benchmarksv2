/* C11Tester shim: route assert() to the model checker so that a failed
 * assertion is reported as a bug instead of aborting the process. */
#include_next <assert.h>
#include <stdbool.h>
#undef assert
#ifdef __cplusplus
extern "C"
#endif
void model_assert(bool expr, const char *file, int line);
#ifdef NDEBUG
#define assert(e) ((void)0)
#else
#define assert(e) model_assert((e), __FILE__, __LINE__)
#endif
