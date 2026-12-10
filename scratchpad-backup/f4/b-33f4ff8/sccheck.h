/** @file sccheck.h
 *  @brief Exact RC11 consistency check for a reads-from graph (lazy SC).
 *
 *  Given the executed events of a graph and their reads-from edges, decide
 *  whether some coherence order makes the graph RC11-consistent (coherent,
 *  RMW-atomic, psc acyclic).  hb is taken from the actions' clock vectors.
 *  The search is deterministic in the order of the input events, so it also
 *  serves as TruSt's GetConsCO.  See doc/genmc-mode.md, section 4.3.
 */

#ifndef __SCCHECK_H__
#define __SCCHECK_H__

#include <inttypes.h>
#include "classlist.h"
#include "mymemory.h"

class SCCheck {
public:
	SCCheck();
	~SCCheck();

	/** Start a new problem. */
	void reset();
	/** Add an executed memory access or fence.  Returns its node index. */
	int addEvent(ModelAction *act, ClockVector *naPredCv = NULL, bool readOnly = false);
	/** Add the read being decided: not yet in the execution; its hb
	 *  predecessors are given by cv (and acqcv when it acquires from rf). */
	int addPending(ModelAction *act, ClockVector *cv, ClockVector *acqcv, ModelAction *rf);
	/** Is there a coherence order making the graph consistent?  If the
	 *  search exceeds its step limit it gives up (gaveUp()) and returns
	 *  false: the caller must report and count it. */
	bool consistent();
	/** Did the last consistent() give up? */
	bool gaveUp() const { return gave_up; }
	/** After consistent() returned true: the write to loc that the found
	 *  coherence order places last among the input events, or NULL. */
	ModelAction * coMax(void *loc) const;
	/** Does the graph contain any SC access or SC fence? */
	bool hasSC() const { return nsc > 0; }

	MEMALLOC
private:
	struct Node {
		ModelAction *act;
		void *loc;
		int tid;
		uint64_t seq;
		int rf;		/* node index of the write read from, -1 if none */
		ModelAction *rfAct;
		bool isR, isW, isF, isSC, isNA, pending;
		ClockVector *cv, *acqcv;	/* pending read only */
		ClockVector *naPredCv;	/* NA write: cv of the thread's action just before it */
	};

	bool hbAct(int i, int j) const;
	bool poAct(int i, int j) const;
	void buildStatic();
	bool closeCo(uint64_t *co) const;
	bool pscAcyclic(const uint64_t *co) const;
	bool search(uint64_t *co, int depth);

	uint64_t * row(uint64_t *m, int i) const { return m + (size_t)i * words; }
	const uint64_t * row(const uint64_t *m, int i) const { return m + (size_t)i * words; }
	static bool get(const uint64_t *r, int j) { return (r[j >> 6] >> (j & 63)) & 1; }
	static void set(uint64_t *r, int j) { r[j >> 6] |= ((uint64_t)1) << (j & 63); }
	uint64_t * newMatrix() const;

	Node *nodes;
	int n, cap, words, nsc;
	uint64_t *hb;		/* strict happens-before */
	uint64_t *hbq;		/* reflexive */
	uint64_t *scbStatic;	/* po | po;hb;po (diff loc) | hb|loc */
	uint64_t *result;	/* co found by consistent() */
	int steps;
	int limit;	/* 0: none */
	bool gave_up;
};

#endif
