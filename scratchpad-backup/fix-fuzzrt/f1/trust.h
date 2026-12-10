/** @file trust.h
 *  @brief TruSt-style exhaustive exploration (GenMC mode).  See
 *  doc/genmc-mode.md for the design.
 *
 *  All exploration state lives in the non-snapshotted (shared) heap, so it
 *  survives the rollback that happens between executions.  STL containers
 *  must not be used here: they allocate from the user heap, which is
 *  snapshotted.
 */

#ifndef __TRUST_H__
#define __TRUST_H__

#include <inttypes.h>
#include <string.h>
#include "mymemory.h"
#include "classlist.h"
#include "modeltypes.h"
#include "sccheck.h"

/** Growable array in the persistent (model) heap.  T must be POD. */
template<typename T>
class PVec {
public:
	PVec() : arr(NULL), sz(0), cap(0) {}
	~PVec() { if (arr) model_free(arr); }
	unsigned int size() const { return sz; }
	bool empty() const { return sz == 0; }
	T & operator[](unsigned int i) { return arr[i]; }
	const T & operator[](unsigned int i) const { return arr[i]; }
	T & back() { return arr[sz - 1]; }
	void push_back(const T &v) { reserve(sz + 1); arr[sz++] = v; }
	void pop_back() { sz--; }
	void clear() { sz = 0; }
	void resize(unsigned int n, const T &fill) {
		reserve(n);
		for (unsigned int i = sz;i < n;i++) arr[i] = fill;
		sz = n;
	}
	void truncate(unsigned int n) { if (n < sz) sz = n; }
	void copy_from(const PVec<T> &o) {
		reserve(o.sz);
		if (o.sz) memcpy(arr, o.arr, sizeof(T) * o.sz);
		sz = o.sz;
	}
	MEMALLOC
private:
	void reserve(unsigned int n) {
		if (n <= cap) return;
		unsigned int ncap = cap ? cap * 2 : 16;
		while (ncap < n) ncap *= 2;
		arr = (T *) model_realloc(arr, sizeof(T) * ncap);
		cap = ncap;
	}
	T *arr;
	unsigned int sz, cap;
};

/** Kinds of graph events. */
enum TKind {
	TK_READ,	/* plain atomic load */
	TK_RMWR,	/* read part of an RMW / CAS */
	TK_WRITE,	/* atomic store / atomic init */
	TK_RMWW,	/* write part of a successful RMW / CAS */
	TK_NAWRITE,	/* lazily materialized non-atomic store (rf target only) */
	TK_FENCE,
	TK_OTHER	/* thread operations, etc. */
};

#define TRUST_NONE (-1)
/** ctid used for the initial value of every location */
#define TRUST_INIT_CTID 0

/** One event of the execution graph (persistent, POD). */
struct TEvent {
	int ctid;	/* canonical thread id */
	int idx;	/* index among the thread's events (TK_NAWRITE: index of
			   the thread's last event before the store, or -1) */
	int stamp;	/* insertion order */
	uint8_t kind;	/* TKind */
	uint8_t atype;	/* action_type_t of the ModelAction, for checking */
	uint8_t mo;	/* memory order */
	uint8_t revisitable;
	uintptr_t loc;	/* location in the execution that recorded the event */
	int rf;		/* reads: stamp of the write read from */
	int child;	/* thread creation: canonical id of the child */
	uint64_t value;
};

enum TWorkKind { TW_READALT, TW_BACKREV };

/** A pending alternative exploration. */
struct TWork {
	uint8_t kind;
	int rstamp;	/* the read whose rf changes */
	int wstamp;	/* the write it will read from */
	int *view;	/* TW_BACKREV: porf view of the write (per ctid: max idx,
			   -1 for none), model_malloc'ed, length nview */
	int nview;
};

/** One level of the exploration stack: a graph plus its pending work. */
struct TFrame {
	PVec<TEvent> graph;	/* sorted by stamp */
	PVec<TWork> work;
	int nextstamp;
	int nextctid;
	int revStamp;	/* read revisited by the backward revisit that created
			   this frame (-1 for the root) */
	MEMALLOC
};

enum TExecStatus {
	TEXEC_COMPLETE,
	TEXEC_BLOCKED,
	TEXEC_PRUNED,	/* inconsistent replay or atomicity violation */
	TEXEC_BUGGY
};

class TrustDriver {
public:
	TrustDriver();
	~TrustDriver();

	/* --- called by the runtime --- */
	/** A new execution starts (right after the snapshot is restored). */
	void beginExecution(ModelExecution *exec);
	/** Pick the next thread to run, or NULL if none can run. */
	Thread * selectThread();
	/** A visible action is about to be processed; establishes its
	 *  identity.  rmwPart: the action completes an RMW whose read part
	 *  was already processed (curr is then the merged action). */
	void beginAction(ModelAction *act, bool rmwPart);
	/** The action has been processed. */
	void endAction(ModelAction *act);
	/** Choose what a read reads from.  feasible: the consistent
	 *  candidates.  Returns NULL if the execution must be abandoned. */
	ModelAction * chooseRF(ModelAction *read, SnapVector<ModelAction *> *feasible);
	/** A non-atomic store was materialized as a NONATOMIC_WRITE. */
	void onNAWrite(ModelAction *w, thread_id_t storetid);
	/** A thread was created by act. */
	void onThreadCreate(ModelAction *act, Thread *child);
	/** Mark the current execution as inconsistent: it is abandoned. */
	void prune(const char *why);
	bool isPruned() const { return pruned; }
	/** the execution was cut off by the event bound */
	bool isCutOff() const { return bounded || cutoff; }
	/** The execution must stop now (pruned or over the event bound). */
	bool shouldStop() const { return pruned || bounded; }
	/** The execution ended.  Moves to the next exploration item.
	 *  Returns false when exploration is complete. */
	bool endExecution(TExecStatus status);

	bool inReplay() const { return replayLeft > 0; }
	void printStats() const;
	void printGraph() const;

	int numComplete, numBlocked, numPruned, numBuggy, numDuplicate, numBounded;
	uint64_t nsInExec, nsTotal, tExecStart, tLastEnd;

	MEMALLOC
private:
	TFrame * top() { return stack[stack.size() - 1]; }
	int findStamp(int stamp) const;		/* graph index of stamp, or -1 */
	int ctidOf(thread_id_t tid) const;
	int eventIndexFor(int ctid, int idx) const;
	ModelAction * actionOf(int gi) const { return gi < 0 ? NULL : execAct[gi]; }
	void computePorf(int gi, ModelAction *act);
	bool porfContains(const int *view, int gi) const;
	void calcRevisits(int wgi, ModelAction *w);
	bool maximalExtension(int rgi, int wgi, const int *wview);
	int maxKeptWrite(uintptr_t loc, int rgi, const int *wview);
	bool inKept(int gi, int rstamp, const int *wview) const;
	bool popWork();
	void applyReadAlt(TWork &w);
	void applyBackRev(TWork &w);
	void cutTo(int stamp);
	void buildThreadIndex();
	void appendThreadIndex(int ctid, int idx, int gi);
	int giOfWrite(const ModelAction *w) const;
	int giOfAction(const ModelAction *a) const;
	ModelAction * execActBySeq(modelclock_t seq) const;
	void merge(int *v, int gi);
	int threadCmp(int a, int b) const;
	uint64_t threadHash(int c) const;
	uint64_t eventHash(int gi) const;
	uint64_t graphHash() const;
	bool noteGraph(uint64_t h);
	bool eventLess(int g1, int g2) const;
	bool willWrite(ModelAction *pend, const TEvent &ev) const;
public:
	void noteAtomicityViolation();
	/** A thread took a spin-loop backedge: true if it wrote atomically
	 *  since its previous backedge (then the iteration had an effect). */
	bool spinIterationWrote(thread_id_t tid);
	/** The thread's next atomic load exits a spin loop iff its value
	 *  satisfies (value pred c) on bits-wide integers (an LLVM icmp
	 *  predicate); other values block (GenMC's load annotation). */
	void setSpinAnnot(thread_id_t tid, int pred, int64_t c, int bits);
	/** A spin-loop backedge whose iteration wrote: true if the thread is
	 *  over the event bound and must block (the execution then counts as
	 *  cut off). */
	bool spinOverBound(thread_id_t tid);
	/** GenMC's FAI zero-net-effect loops: a thread about to undo its
	 *  fetch-and-add waits (ZNE_WAIT) while the iteration had no effect
	 *  visible to others: no other write since the iteration began, and
	 *  every access to the location other than FAIs happens before the
	 *  FAI.  An access that breaks this lets the thread continue. */
	bool zneMayPass(ModelAction *act);
	/** Is the graph plus read reading rf RC11-consistent (with SC)?
	 *  acqcv: what the read acquires from rf, if anything. */
	bool scFeasible(ModelAction *read, ModelAction *rf, ClockVector *acqcv);
private:

	PVec<TFrame *> stack;
	PVec<int> thrOff;	/* ctid -> offset into thrEv */
	PVec<int> thrEv;	/* (ctid, idx) -> graph index */
	uint64_t *seenHashes;	/* open addressing table of complete graphs */
	unsigned int seenCap, seenCount;
	PVec<int> parentC;	/* ctid -> ctid of its creator */
	PVec<int> createIdx;	/* ctid -> idx of its creation event */
	PVec<int> createGi;	/* ctid -> graph index of its creation */
	PVec<int> seqR;		/* seq number -> graph index (non-RMW-write part) */
	PVec<int> seqW;		/* seq number -> graph index of the write */
	PVec<ModelAction *> naActs;	/* materialized NA writes this execution */
	PVec<int> naGis;
	PVec<int> scratchW, scratchR, scratchOut, scratchK;
	int revWrite;		/* the write whose revisits are being computed */
	SCCheck *sc;
	PVec<uint8_t> iterWrote;	/* ctid -> atomic write since last backedge
				   (bit 0: any; bit 1: other than fetch-and-op) */
	bool isFaiEvent(int gi) const;
	struct TAnnot { int pred; int bits; int64_t c; };
	PVec<TAnnot> annot;	/* ctid -> pending load annotation (pred 0: none) */
	static bool annotHolds(const TAnnot &a, uint64_t v);
	bool curNew;		/* the current action is new (not replayed) */

	/* --- per-execution state (reset in beginExecution) --- */
	ModelExecution *exec;
	PVec<int> rt2c;		/* runtime thread id -> canonical id */
	PVec<int> c2rt;		/* canonical id -> runtime thread id */
	PVec<int> nextIdx;	/* canonical id -> index of its next event */
	PVec<ModelAction *> execAct;	/* graph index -> executed action */
	PVec<int> porf;		/* graph index * nthreadsCap + ctid */
	int nthreadsCap;
	int replayLeft;		/* graph events not yet executed */
	int curGi;		/* graph index of the action being processed */
	bool pruned;
	bool bounded;		/* over params.trustbound events: stop */
	bool cutoff;		/* a thread was blocked by the bound */
	bool atomicityViolation;
};

extern TrustDriver *trust;	/* NULL unless exploring in TruSt mode */

#endif
