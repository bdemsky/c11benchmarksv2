/** @file cmodelint.h
 *  @brief C interface to the model checker.
 */

#ifndef CMODELINT_H
#define CMODELINT_H
#include <inttypes.h>
#include "memoryorder.h"

#if __cplusplus
using std::memory_order;
extern "C" {
#else
typedef int bool;
#endif


uint64_t model_read_action(void * obj, memory_order ord);
void model_write_action(void * obj, memory_order ord, uint64_t val);
void model_init_action(void * obj, uint64_t val);
uint64_t model_rmwr_action(void *obj, memory_order ord);
uint64_t model_rmwrcas_action(void *obj, memory_order ord, uint64_t oval, int size);
void model_rmw_action(void *obj, memory_order ord, uint64_t val);
void model_rmwc_action(void *obj, memory_order ord);
void model_fence_action(memory_order ord);

uint64_t model_rmwr_action_helper(void *obj, int atomic_index, const char *position);
uint64_t model_rmwr_sized_action_helper(void *obj, int atomic_index, int bytes, const char *position);
uint64_t model_rmwrcas_action_helper(void *obj, int atomic_index, uint64_t oval, int size, const char *position);
void model_rmw_action_helper(void *obj, uint64_t val, int atomic_index, const char *position);
void model_rmwc_action_helper(void *obj, int atomic_index, const char *position);
// void model_fence_action_helper(int atomic_index);

/* the following functions are used by llvm pass */
// cds volatile loads
uint8_t cds_volatile_load8(void * obj, const char * position);
uint16_t cds_volatile_load16(void * obj, const char * position);
uint32_t cds_volatile_load32(void * obj, const char * position);
uint64_t cds_volatile_load64(void * obj, const char * position);

// cds volatile stores
void cds_volatile_store8(void * obj, uint8_t val, const char * position);
void cds_volatile_store16(void * obj, uint16_t val, const char * position);
void cds_volatile_store32(void * obj, uint32_t val, const char * position);
void cds_volatile_store64(void * obj, uint64_t val, const char * position);

void cds_atomic_init8(void * obj, uint8_t val, const char * position);
void cds_atomic_init16(void * obj, uint16_t val, const char * position);
void cds_atomic_init32(void * obj, uint32_t val, const char * position);
void cds_atomic_init64(void * obj, uint64_t val, const char * position);

uint8_t  cds_atomic_load8(void * obj, int atomic_index, const char * position);
uint16_t cds_atomic_load16(void * obj, int atomic_index, const char * position);
uint32_t cds_atomic_load32(void * obj, int atomic_index, const char * position);
uint64_t cds_atomic_load64(void * obj, int atomic_index, const char * position);

void cds_atomic_store8(void * obj, uint8_t val, int atomic_index, const char * position);
void cds_atomic_store16(void * obj, uint16_t val, int atomic_index, const char * position);
void cds_atomic_store32(void * obj, uint32_t val, int atomic_index, const char * position);
void cds_atomic_store64(void * obj, uint64_t val, int atomic_index, const char * position);


// cds atomic exchange
uint8_t cds_atomic_exchange8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_exchange16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_exchange32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_exchange64(void* addr, uint64_t val, int atomic_index, const char * position);
// cds atomic fetch add
uint8_t  cds_atomic_fetch_add8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_add16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_add32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_add64(void* addr, uint64_t val, int atomic_index, const char * position);
// cds atomic fetch sub
uint8_t  cds_atomic_fetch_sub8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_sub16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_sub32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_sub64(void* addr, uint64_t val, int atomic_index, const char * position);
// cds atomic fetch and
uint8_t cds_atomic_fetch_and8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_and16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_and32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_and64(void* addr, uint64_t val, int atomic_index, const char * position);
// cds atomic fetch or
uint8_t cds_atomic_fetch_or8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_or16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_or32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_or64(void* addr, uint64_t val, int atomic_index, const char * position);
// cds atomic fetch xor
uint8_t cds_atomic_fetch_xor8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_xor16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_xor32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_xor64(void* addr, uint64_t val, int atomic_index, const char * position);

uint8_t cds_atomic_fetch_max8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_max16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_max32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_max64(void* addr, uint64_t val, int atomic_index, const char * position);

uint8_t cds_atomic_fetch_min8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_min16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_min32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_min64(void* addr, uint64_t val, int atomic_index, const char * position);

uint8_t cds_atomic_fetch_umax8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_umax16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_umax32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_umax64(void* addr, uint64_t val, int atomic_index, const char * position);

uint8_t cds_atomic_fetch_umin8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_umin16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_umin32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_umin64(void* addr, uint64_t val, int atomic_index, const char * position);

uint8_t cds_atomic_fetch_nand8(void* addr, uint8_t val, int atomic_index, const char * position);
uint16_t cds_atomic_fetch_nand16(void* addr, uint16_t val, int atomic_index, const char * position);
uint32_t cds_atomic_fetch_nand32(void* addr, uint32_t val, int atomic_index, const char * position);
uint64_t cds_atomic_fetch_nand64(void* addr, uint64_t val, int atomic_index, const char * position);

// cds atomic compare and exchange (strong)
uint8_t cds_atomic_compare_exchange8_v1(void* addr, uint8_t expected, uint8_t desire,
																				int atomic_index_succ, int atomic_index_fail, const char *position);
uint16_t cds_atomic_compare_exchange16_v1(void* addr, uint16_t expected, uint16_t desire,
																					int atomic_index_succ, int atomic_index_fail, const char *position);
uint32_t cds_atomic_compare_exchange32_v1(void* addr, uint32_t expected, uint32_t desire,
																					int atomic_index_succ, int atomic_index_fail, const char *position);
uint64_t cds_atomic_compare_exchange64_v1(void* addr, uint64_t expected, uint64_t desire,
																					int atomic_index_succ, int atomic_index_fail, const char *position);

bool cds_atomic_compare_exchange8_v2(void* addr, uint8_t* expected, uint8_t desired,
																		 int atomic_index_succ, int atomic_index_fail, const char *position);
bool cds_atomic_compare_exchange16_v2(void* addr, uint16_t* expected, uint16_t desired,
																			int atomic_index_succ, int atomic_index_fail, const char *position);
bool cds_atomic_compare_exchange32_v2(void* addr, uint32_t* expected, uint32_t desired,
																			int atomic_index_succ, int atomic_index_fail, const char *position);
bool cds_atomic_compare_exchange64_v2(void* addr, uint64_t* expected, uint64_t desired,
																			int atomic_index_succ, int atomic_index_fail, const char *position);

// cds atomic thread fence
void cds_atomic_thread_fence(int atomic_index, const char * position);

void cds_func_entry(const char * funcName);
void cds_assume(int cond, const char * position);
void model_assume(bool cond);
void __VERIFIER_assume(int cond);
void __VERIFIER_assert(int cond);
void __VERIFIER_error(void);
void cds_spin_start();
/** -g: the reads that decide whether the current thread blocks start here
 *  (see ModelExecution::blocked_is_deadlock) */
#define BLOCK_NONE	0	/* never report as a deadlock */
#define BLOCK_PRIM	1	/* a blocking primitive (mutex, condvar, ...) */
#define BLOCK_SPIN	2	/* a spin-loop iteration */
#define BLOCK_TIMEOUT	3	/* a timed-wait retry loop (-T), from its first timeout */
void cds_block_region(int kind);
void cds_zne_fai(void * obj, const char * position);
void cds_zne_lock(const char * position);
void cds_spin_annot(int pred, int64_t c, int bits);
void cds_spin_block(const char * position);
uint64_t cds_spin_begin(int report);
void cds_spin_end(const char * position, uint64_t start);
void cds_zne_fai_since(void * obj, const char * position, uint64_t start);
void cds_spin_enter(int report, uint64_t * rec);
void cds_spin_exit(const char * position, const uint64_t * rec);
void cds_zne_fai_rec(void * obj, const char * position, const uint64_t * rec);
void cds_func_exit(const char * funcName);

#if __cplusplus
}
#endif

#endif
