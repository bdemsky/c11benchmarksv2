# Gate 49: TI-22 (rwlock unlock by a non-holder), ti22 2e0995e (cb6e5c0..ti22)

Verdict: **pass, no majors.**

## Runs (wt-ti22 libmodel.so, CDSPASS=lib-next/libCDSPass.so)
- test/regress/run.sh (full): 1692 passed, 0 failed.
- test/trust/window-scripts.sh: 53 passed, 0 failed.
- window-oracle.py --park --fork-replay test/trust/window-park/rwlock-*.c: 293 windows, 0 failed;
  fork vs replay 364 windows, 2870 scripts identical.
- test/hybrid/fork-replay.sh test/regress/session-stops-rwlock.c: 1 passed (21 scripts identical).
- A correct custom program (two readers, each with an rdlock and a nested tryrdlock, a timedrdlock
  with deadline 0, then main's trywrlock, timedwrlock and wrlock, then destroy/init at the same
  address and a recursive rdlock x2): -g 1958 complete / 0 buggy, -x500 0 buggy,
  --window 20/40 0 buggy, oracle --fork-replay with 198124 window scripts identical fork vs replay.
  No "does not hold" in any run.

## Code review (majors checked, none found)
- **Allocation:** rw_held is a SnapVector (SNAPSHOTALLOC, its array is snapshot_malloc). It is
  owned by Thread, which is itself on the snapshot heap (Thread_malloc). So it rolls back with every
  snapshot restore (executions, sessions, nested fork windows). It is not in user memory, and its
  address never reaches an action. The key is the program's own rw pointer, which is only compared.
- **Windows and fork-replay:** the prefix runs the real lock code in the process that the window
  forks from (or re-runs it under --window-replay), so the record is populated with nothing to
  adopt. Oracle and fork-replay confirm this.
- **Try, timed and blocking paths:** the record is updated only on r==0 (rd) and after the HELD
  store (wr); EBUSY and ETIMEDOUT leave it untouched. Read recursion counts per lock.
- **Word classification:** on a correct unlock, a write holder's word is HELD or WRITER
  (>= RWLOCK_WAITING) and a read holder's is a count (< WAITING; a writer cannot CAS a nonzero
  word). So the new disagreement check fires only on real misuse.
- **destroy/init reuse:** the entry is dropped on the last unlock, so a re-initialized lock at the
  same address starts clean.

## Minors
- m1: the failure branch adds a model_rmwc after an rmwr whose value was nonzero (the
  h==NULL/disagree case). Trace hashes change only for buggy programs, which is expected, but it is
  worth stating in the commit or doc.

## Constraints / pre-existing (not caused by this diff; same on lib-next = cb6e5c0)
- **P1 (pre-existing, new TI candidate):** a false "Deadlock detected" under randomized execution -m with timed
  rwlocks. Reproducer: the custom program above (rw-recur.c, appended below), with
  `C11TESTER="-x1000 -m 2 -f 1 --seed 7"`: 6 buggy on lib-next and also on ti22. 0 buggy without
  -m, and 0 buggy with the timed calls removed.
- **P2 (pre-existing, new TI candidate):** window-oracle mismatches ("window has executions -g does
  not", init's words read as plain:0) for pthread_rwlock_destroy + pthread_rwlock_init at the same
  address after the window's cut. rw-recur.c: 9/36 windows fail on both lib-next and ti22 (same
  cuts). Without the destroy/init tail: 0/36. Likely cause: under -g, init stores only to words
  with `trust->hasLocation()`, and the window's lazily adopted prefix locations are not in that set.

## Appendix: rw-recur.c
```c
/* read-lock recursion, try/timed locks, a writer; correct program */
#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
atomic_int x;
void *rd(void *a) {
	pthread_rwlock_rdlock(&rw);
	if (pthread_rwlock_tryrdlock(&rw) == 0) {
		atomic_load_explicit(&x, memory_order_relaxed);
		pthread_rwlock_unlock(&rw);
	}
	atomic_load_explicit(&x, memory_order_relaxed);
	pthread_rwlock_unlock(&rw);
	struct timespec ts = {0, 0};
	if (pthread_rwlock_timedrdlock(&rw, &ts) == 0)
		pthread_rwlock_unlock(&rw);
	return 0;
}
int main() {
	pthread_t p, q;
	pthread_create(&p, 0, rd, 0);
	pthread_create(&q, 0, rd, 0);
	if (pthread_rwlock_trywrlock(&rw) == 0) {
		atomic_store_explicit(&x, 1, memory_order_relaxed);
		pthread_rwlock_unlock(&rw);
	}
	struct timespec ts = {0, 0};
	if (pthread_rwlock_timedwrlock(&rw, &ts) == 0) {
		atomic_store_explicit(&x, 2, memory_order_relaxed);
		pthread_rwlock_unlock(&rw);
	}
	pthread_rwlock_wrlock(&rw);
	atomic_store_explicit(&x, 3, memory_order_relaxed);
	pthread_rwlock_unlock(&rw);
	pthread_join(p, 0);
	pthread_join(q, 0);
	pthread_rwlock_destroy(&rw);
	pthread_rwlock_init(&rw, 0);
	pthread_rwlock_rdlock(&rw);
	pthread_rwlock_rdlock(&rw);
	pthread_rwlock_unlock(&rw);
	pthread_rwlock_unlock(&rw);
	return 0;
}
```
