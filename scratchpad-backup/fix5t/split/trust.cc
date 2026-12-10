/** @file trust.cc
 *  @brief TruSt-style exhaustive exploration (GenMC mode).
 *
 *  See doc/genmc-mode.md.  Terminology:
 *    gi     index of an event in the top frame's graph (sorted by stamp)
 *    stamp  insertion order of an event; stable across executions
 *    ctid   canonical thread id (stable across executions)
 */

#include <stdio.h>
#include <string.h>
#include "trust.h"
#include "model.h"
#include "execution.h"
#include "cyclegraph.h"
#include "action.h"
#include "threads-model.h"
#include "schedule.h"
#include "common.h"
#include "clockvector.h"
#include <time.h>

static uint64_t nowNs()
{
	struct timespec ts;
	model_clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000000000ULL + ts.tv_nsec;
}

TrustDriver *trust = NULL;
static const char *failWhy = "";
static char failBuf[128];
static bool failMonotone;

#define PORF_STRIDE 64		/* initial porf stride (canonical threads); grows */

static bool scRelevantKind(int k);
static bool isReadKind(int k) { return k == TK_READ || k == TK_RMWR; }
static bool isWriteKind(int k) { return k == TK_WRITE || k == TK_RMWW || k == TK_NAWRITE; }

static int kindOf(ModelAction *act, bool rmwPart)
{
	if (rmwPart)
		return TK_RMWW;
	switch (act->get_type()) {
	case ATOMIC_READ:
		return TK_READ;
	case ATOMIC_RMWR:
	case ATOMIC_RMWRCAS:
		return TK_RMWR;
	case ATOMIC_WRITE:
	case ATOMIC_INIT:
		return TK_WRITE;
	case NONATOMIC_WRITE:
		return TK_NAWRITE;
	case ATOMIC_FENCE:
		return TK_FENCE;
	default:
		return TK_OTHER;
	}
}

static const char * kindStr(int k)
{
	switch (k) {
	case TK_READ: return "R";
	case TK_RMWR: return "Rx";
	case TK_WRITE: return "W";
	case TK_RMWW: return "Wx";
	case TK_NAWRITE: return "Wna";
	case TK_FENCE: return "F";
	default: return "-";
	}
}

TrustDriver::TrustDriver() :
	numComplete(0), numBlocked(0), numPruned(0), numBuggy(0), numDuplicate(0), numBounded(0), timeoutCutWarned(false),
	numLost(0), numScGiveUp(0),
	nsInExec(0), nsTotal(0), tExecStart(0), tLastEnd(0),
	exec(NULL), nthreadsCap(PORF_STRIDE), replayLeft(0), curGi(-1),
	pruned(false), atomicityViolation(false)
{
	sc = new SCCheck();
	seenHashes = NULL;
	seenCap = seenCount = 0;
	locCount = 0;
	nextLcid = 1;
	lostThisExec = false;
	struct timespec ts;
	model_clock_gettime(CLOCK_REALTIME, &ts);
	vtBaseReal = (uint64_t)ts.tv_sec * 1000000000ULL + ts.tv_nsec;
	model_clock_gettime(CLOCK_MONOTONIC, &ts);
	vtBaseMono = (uint64_t)ts.tv_sec * 1000000000ULL + ts.tv_nsec;
	TFrame *f = new TFrame();
	f->nextstamp = 1;
	f->nextctid = 2;	/* 0: init/model thread, 1: main */
	f->revStamp = -1;
	stack.push_back(f);
}

TrustDriver::~TrustDriver()
{
}

/* ------------------------------------------------------------------ */
/* Per-execution bookkeeping                                           */
/* ------------------------------------------------------------------ */

void TrustDriver::beginExecution(ModelExecution *e)
{
	exec = e;
	tExecStart = nowNs();
	if (tLastEnd == 0)
		tLastEnd = tExecStart;
	TFrame *f = top();
	rt2c.clear();
	rt2c.resize(2, 0);
	rt2c[1] = 1;
	c2rt.clear();
	c2rt.resize(f->nextctid, -1);
	c2rt[0] = 0;
	c2rt[1] = 1;
	nextIdx.clear();
	nextIdx.resize(f->nextctid, 0);
	iterWrote.clear();
	iterWrote.resize(f->nextctid, 3);
	nWrites.clear();
	nEff.clear();
	nEffNonFai.clear();
	zneStart.clear();
	nReads.clear();
	vtLast.clear();
	evTime.clear();
	to.clear();
	for (unsigned int i = 0;i < toKeys.size();i++)
		if (toKeys[i])
			toKeys[i]->clear();
	for (unsigned int i = 0;i < toWin.size();i++)
		if (toWin[i])
			toWin[i]->clear();
	annot.clear();
	curAnnot.pred = 0;
	execAct.clear();
	execAct.resize(f->graph.size(), NULL);
	porf.clear();
	porf.resize(f->graph.size() * nthreadsCap, -1);
	createGi.clear();
	createGi.resize(f->nextctid, -1);
	seqR.clear();
	seqW.clear();
	naActs.clear();
	naGis.clear();
	minReader.clear();
	scEvents = 0;
	{
		TLocEnt none = { 0, 0 };
		locTab.clear();
		locTab.resize(locTab.size() ? locTab.size() : 1024, none);
		locCount = 0;
	}
	lostThisExec = false;
	replayLeft = 0;
	for (unsigned int i = 0;i < f->graph.size();i++)
		if (f->graph[i].kind != TK_NAWRITE)
			replayLeft++;
	buildThreadIndex();
	curGi = -1;
	pruned = false;
	bounded = false;
	cutoff = false;
	atomicityViolation = false;
}

/** Structural order on threads: main < its children in creation order <
 *  their children ...; a thread's path is the list of creation indices
 *  from main.  Unlike ctids, this depends only on the graph. */
int TrustDriver::threadCmp(int a, int b) const
{
	if (a == b)
		return 0;
	if (a == TRUST_INIT_CTID)
		return -1;
	if (b == TRUST_INIT_CTID)
		return 1;
	/* compare the paths without collecting them (nesting is unbounded):
	 * bring both to the same depth, then climb to sibling ancestors */
	int da = 0, db = 0;
	for (int c = a;c > 1 && c < (int)parentC.size();c = parentC[c])
		da++;
	for (int c = b;c > 1 && c < (int)parentC.size();c = parentC[c])
		db++;
	int x = a, y = b;
	for (int d = da;d > db;d--)
		x = parentC[x];
	for (int d = db;d > da;d--)
		y = parentC[y];
	if (x == y)	/* one path is a prefix of the other: shorter first */
		return da < db ? -1 : 1;
	int d = da < db ? da : db;
	if (d == 0)
		return a < b ? -1 : 1;	/* unreachable for distinct threads */
	for (;d > 1 && parentC[x] != parentC[y];d--) {
		x = parentC[x];
		y = parentC[y];
	}
	if (createIdx[x] != createIdx[y])
		return createIdx[x] < createIdx[y] ? -1 : 1;
	return a < b ? -1 : 1;	/* unreachable for distinct threads */
}

static uint64_t mix(uint64_t x)
{
	x ^= x >> 33;
	x *= 0xff51afd7ed558ccdULL;
	x ^= x >> 33;
	x *= 0xc4ceb9fe1a85ec53ULL;
	x ^= x >> 33;
	return x;
}

/** Hash of a thread's structural path (see threadCmp). */
uint64_t TrustDriver::threadHash(int c) const
{
	uint64_t h = 0x1234567;
	if (c == TRUST_INIT_CTID)
		return h;
	for (;c > 1 && c < (int)parentC.size();c = parentC[c])
		h = mix(h ^ (uint64_t)(createIdx[c] + 1));
	return mix(h ^ 0xabcdef);
}

uint64_t TrustDriver::eventHash(int gi) const
{
	const TEvent &ev = stack[stack.size() - 1]->graph[gi];
	/* An NA write is identified by its thread and preceding event; the
	 * reads from it (hashed with it) tell which location it wrote. */
	return mix(threadHash(ev.ctid) ^ ((uint64_t)(ev.idx + 2) << 8) ^ ev.kind);
}

/** Order-independent hash of the reads-from graph. */
uint64_t TrustDriver::graphHash() const
{
	const TFrame *f = stack[stack.size() - 1];
	uint64_t h = 0;
	for (unsigned int i = 0;i < f->graph.size();i++) {
		const TEvent &ev = f->graph[i];
		uint64_t e = eventHash(i);
		if (isReadKind(ev.kind)) {
			int w = findStamp(ev.rf);
			e = mix(e ^ (w >= 0 ? eventHash(w) * 31 : 7));
		}
		h += e;
	}
	return h;
}

/** Record a complete graph.  Returns false if it was seen before. */
bool TrustDriver::noteGraph(uint64_t h)
{
	if (h == 0)
		h = 1;
	if (2 * (seenCount + 1) > seenCap) {
		unsigned int ncap = seenCap ? seenCap * 2 : 1024;
		uint64_t *n = (uint64_t *) model_calloc(ncap, sizeof(uint64_t));
		for (unsigned int i = 0;i < seenCap;i++)
			if (seenHashes[i]) {
				unsigned int j = mix(seenHashes[i]) & (ncap - 1);
				while (n[j]) j = (j + 1) & (ncap - 1);
				n[j] = seenHashes[i];
			}
		if (seenHashes)
			model_free(seenHashes);
		seenHashes = n;
		seenCap = ncap;
	}
	unsigned int j = mix(h) & (seenCap - 1);
	while (seenHashes[j]) {
		if (seenHashes[j] == h)
			return false;
		j = (j + 1) & (seenCap - 1);
	}
	seenHashes[j] = h;
	seenCount++;
	return true;
}

/** Graph-determined total order on events (thread path, then index). */
bool TrustDriver::eventLess(int g1, int g2) const
{
	const TEvent &a = stack[stack.size() - 1]->graph[g1];
	const TEvent &b = stack[stack.size() - 1]->graph[g2];
	int c = threadCmp(a.ctid, b.ctid);
	if (c != 0)
		return c < 0;
	return a.idx < b.idx;
}

/** Index graph events by (ctid, idx) for the replay. */
void TrustDriver::buildThreadIndex()
{
	TFrame *f = top();
	while ((int)thrEv.size() < f->nextctid)
		thrEv.push_back(new PVec<int>());
	for (unsigned int c = 0;c < thrEv.size();c++)
		thrEv[c]->clear();
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (ev.kind == TK_NAWRITE)
			continue;
		PVec<int> *l = thrEv[ev.ctid];
		if ((int)l->size() <= ev.idx)
			l->resize(ev.idx + 1, -1);
		(*l)[ev.idx] = i;
	}
	parentC.clear();
	parentC.resize(f->nextctid, -1);
	createIdx.clear();
	createIdx.resize(f->nextctid, -1);
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (ev.child != TRUST_NONE && ev.child < f->nextctid) {
			parentC[ev.child] = ev.ctid;
			createIdx[ev.child] = ev.idx;
		}
	}
}

int TrustDriver::eventIndexFor(int ctid, int idx) const
{
	if (ctid < 0 || ctid >= (int)thrEv.size() || idx < 0)
		return -1;
	const PVec<int> *l = thrEv[ctid];
	if (idx >= (int)l->size())
		return -1;
	return (*l)[idx];
}

int TrustDriver::findStamp(int stamp) const
{
	const PVec<TEvent> &g = stack[stack.size() - 1]->graph;
	int lo = 0, hi = (int)g.size() - 1;
	while (lo <= hi) {
		int mid = (lo + hi) / 2;
		if (g[mid].stamp == stamp)
			return mid;
		if (g[mid].stamp < stamp)
			lo = mid + 1;
		else
			hi = mid - 1;
	}
	return -1;
}

int TrustDriver::ctidOf(thread_id_t tid) const
{
	int t = id_to_int(tid);
	if (t >= (int)rt2c.size())
		return -1;
	return rt2c[t];
}

int TrustDriver::giOfWrite(const ModelAction *w) const
{
	modelclock_t s = w->get_seq_number();
	if (w->get_type() == NONATOMIC_WRITE) {
		/* NA writes reuse the sequence number of an earlier action, so
		 * they are looked up separately */
		for (unsigned int i = 0;i < naActs.size();i++)
			if (naActs[i] == w)
				return naGis[i];
		return -1;
	}
	if (s >= seqW.size())
		return -1;
	return seqW[s];
}

int TrustDriver::giOfAction(const ModelAction *a) const
{
	modelclock_t s = a->get_seq_number();
	if (s >= seqR.size())
		return -1;
	return seqR[s];
}

/* ------------------------------------------------------------------ */
/* Scheduling                                                           */
/* ------------------------------------------------------------------ */

bool valequals(uint64_t val1, uint64_t val2, int size);

/** Will the RMW read pend, reading as recorded in ev, also write?  A CAS
 *  whose recorded source does not hold the expected value fails. */
bool TrustDriver::willWrite(ModelAction *pend, const TEvent &ev) const
{
	if (pend == NULL || !pend->is_rmwrcas())
		return true;
	const TFrame *f = stack[stack.size() - 1];
	int wgi = findStamp(ev.rf);
	if (wgi < 0)
		return true;
	uint64_t v = execAct[wgi] ? execAct[wgi]->get_write_value() : f->graph[wgi].value;
	return valequals(v, pend->get_value(), pend->getSize());
}

Thread * TrustDriver::selectThread()
{
	if (pruned)
		return NULL;
	TFrame *f = top();
	Scheduler *sched = model->getScheduler();
	Thread *best = NULL;
	int bestKey = 0;
	bool replaying = replayLeft > 0;
	for (unsigned int i = MAIN_THREAD_ID;i < exec->get_num_threads();i++) {
		thread_id_t tid = int_to_id(i);
		Thread *t = exec->get_thread(tid);
		/* a thread in the sleep set is blocked (timed wait, sleep), except
		 * that a replay wakes it where the recorded execution did: when its
		 * next recorded event comes next (below) */
		if (t->is_complete() || !t->get_pending() || !sched->is_enabled(tid))
			continue;
		bool asleep = sched->is_sleep_set(tid);
		if (asleep && !replaying)
			continue;
		if (!asleep && !exec->check_action_enabled(t->get_pending()))
			continue;
		int ctid = rt2c[i];
		int key;
		if (replaying) {
			int gi = eventIndexFor(ctid, nextIdx[ctid]);
			if (gi < 0)
				continue;
			TEvent &ev = f->graph[gi];
			if (isReadKind(ev.kind)) {
				int wgi = findStamp(ev.rf);
				if (wgi >= 0 && f->graph[wgi].kind != TK_NAWRITE && execAct[wgi] == NULL)
					continue;	/* source not executed yet */
			}
			/* An RMW read whose write part is not in the graph will
			 * add a new event right after it: run it last. */
			if (ev.kind == TK_RMWR && replayLeft > 1 && ev.stamp == f->revStamp &&
					eventIndexFor(ctid, ev.idx + 1) < 0 && willWrite(t->get_pending(), ev))
				continue;
			key = ev.stamp;
		} else {
			key = ctid;	/* next_P: structurally smallest thread first */
		}
		bool better;
		if (best == NULL)
			better = true;
		else if (replaying)
			better = key < bestKey;
		else
			better = threadCmp(key, bestKey) < 0;
		if (better) {
			best = t;
			bestKey = key;
		}
	}
	if (best == NULL && !replaying) {
		/* Nothing else can run: time out the thread that has been in a
		 * timed wait or sleep the longest (its action has the smallest
		 * sequence number; runtime thread ids differ between replays, and
		 * a thread that sleeps again lets the others go first, as poll
		 * loops need: see epoll.cc).  A timeout is explored only where it
		 * is the sole way forward. */
		modelclock_t oldest = 0;
		for (unsigned int i = MAIN_THREAD_ID;i < exec->get_num_threads();i++) {
			thread_id_t tid = int_to_id(i);
			Thread *t = exec->get_thread(tid);
			if (t->is_complete() || !t->get_pending() || !sched->is_sleep_set(tid))
				continue;
			modelclock_t s = t->get_pending()->get_seq_number();
			if (best == NULL || s < oldest) {
				best = t;
				oldest = s;
			}
		}
	}
	if (best == NULL && !replaying) {
		/* Nothing can run, nor time out: a loop blocked by repeated
		 * timeouts whose reads see the latest writes may be bounded,
		 * so it goes on (timeoutMayPass) */
		Thread *t = exec->resumable_timeout();
		if (t != NULL) {
			timeoutOf(rt2c[id_to_int(t->get_id())])->grant = true;
			return t;
		}
	}
		if (best != NULL && sched->is_sleep_set(best->get_id())) {
		sched->remove_sleep(best);
		best->set_wakeup_state(true);
		exec->remove_condvar_waiter(best);
		return best;
	}
	if (best == NULL && model->params.verbose >= 3) {
		for (unsigned int i = MAIN_THREAD_ID;i < exec->get_num_threads();i++) {
			Thread *t = exec->get_thread(int_to_id(i));
			ModelAction *p = t->get_pending();
			model_print("TruSt: no thread: T%u complete=%d pending=%d enabled=%d at %s\n", i,
									t->is_complete(), p ? (int)p->get_type() : -1,
									sched->is_enabled(int_to_id(i)),
									p && p->get_position() ? p->get_position() : "?");
		}
	}
	if (best == NULL && replaying) {
		/* porf is acyclic, so this means the program did not replay the
		 * recorded execution (e.g., a revisited read made a thread block) */
		prune("replay cannot make progress");
	}
	return best;
}

/* ------------------------------------------------------------------ */
/* Events                                                               */
/* ------------------------------------------------------------------ */

void TrustDriver::beginAction(ModelAction *act, bool rmwPart)
{
	TFrame *f = top();
	int ctid = ctidOf(act->get_tid());
	ASSERT(ctid >= 0);
	int idx = nextIdx[ctid]++;
	int kind = kindOf(act, rmwPart);
	/* A load annotation applies to the thread's very next action only
	 * (CDSPass places it right before the load), and is consumed by it
	 * whatever happens to the action. */
	curAnnot.pred = 0;
	if ((unsigned)ctid < annot.size() && annot[ctid].pred) {
		if (annot[ctid].idx == idx && kind == TK_READ)
			curAnnot = annot[ctid];
		annot[ctid].pred = 0;
	}
	int gi = eventIndexFor(ctid, idx);
	curNew = (gi < 0);
	uintptr_t loc = (uintptr_t)act->get_location();
	bool memEv = kind != TK_OTHER && kind != TK_FENCE;
	if (gi >= 0) {
		TEvent &ev = f->graph[gi];
		/* the event's location in this execution has its recorded class */
		if (memEv && ev.kind == kind) {
			ev.loc = loc;
			bindLcid(loc, ev.lcid);
		}
		if (ev.kind != kind) {
			model_print("TruSt: replay mismatch at thread %d event %d: expected %s, got %s (program not deterministic?)\n",
									ctid, idx, kindStr(ev.kind), kindStr(kind));
			prune("replay mismatch");
		}
		replayLeft--;
	} else {
		if (replayLeft > 0 && !rmwPart) {
			model_print("TruSt: new event before replay finished (thread %d event %d)\n", ctid, idx);
		}
		if ((int)f->graph.size() >= model->params.trustbound && !bounded) {
			bounded = true;
			if (numBounded == 0)
				model_print("TruSt: WARNING: execution exceeded %d events (non-terminating loop?); "
										"such executions are cut off and counted as blocked, so "
										"exploration is incomplete (see -b)\n", model->params.trustbound);
		}
		TEvent ev;
		memset(&ev, 0, sizeof(ev));
		ev.ctid = ctid;
		ev.idx = idx;
		ev.stamp = f->nextstamp++;
		ev.kind = kind;
		ev.atype = act->get_type();
		ev.mo = act->get_mo();
		ev.revisitable = 1;
		ev.loc = loc;
		ev.lcid = 0;
		if (memEv) {
			ev.lcid = lookupLcid(loc);
			if (ev.lcid == 0) {
				ev.lcid = nextLcid++;
				bindLcid(loc, ev.lcid);
			}
		}
		ev.rf = TRUST_NONE;
		ev.child = TRUST_NONE;
		ev.value = act->get_value();
		f->graph.push_back(ev);
		gi = f->graph.size() - 1;
		execAct.push_back(NULL);
		porf.resize(f->graph.size() * nthreadsCap, -1);
		/* keep the thread index usable for lookups of this event */
		appendThreadIndex(ctid, idx, gi);
	}
	curGi = gi;
}

/** Make a new event visible to eventIndexFor (cheap append: new events
 *  of a thread always come after its replayed ones). */
void TrustDriver::appendThreadIndex(int ctid, int idx, int gi)
{
	while ((int)thrEv.size() <= ctid)
		thrEv.push_back(new PVec<int>());
	PVec<int> *l = thrEv[ctid];
	if ((int)l->size() <= idx)
		l->resize(idx + 1, -1);
	(*l)[idx] = gi;
}

void TrustDriver::endAction(ModelAction *act)
{
	if (curGi < 0)
		return;
	TFrame *f = top();
	int gi = curGi;
	TEvent &ev = f->graph[gi];
	execAct[gi] = act;
	modelclock_t s = act->get_seq_number();
	if (isWriteKind(ev.kind)) {
		if (s >= seqW.size()) seqW.resize(s + 1, -1);
		seqW[s] = gi;
	}
	if (ev.kind != TK_RMWW) {
		if (s >= seqR.size()) seqR.resize(s + 1, -1);
		seqR[s] = gi;
	}
	if (ev.kind == TK_WRITE || ev.kind == TK_RMWW)
		ev.value = act->get_write_value();
	if (ev.kind != TK_RMWW && ev.kind != TK_NAWRITE && scRelevantKind(ev.kind) && act->is_seqcst())
		scEvents++;
	if (isReadKind(ev.kind) && ev.rf != TRUST_NONE) {
		/* readers of each write executed so far (maximalExtension) */
		int wgi = findStamp(ev.rf);
		if (wgi >= 0) {
			if (minReader.size() < f->graph.size())
				minReader.resize(f->graph.size(), 0x7fffffff);
			if (gi < minReader[wgi])
				minReader[wgi] = gi;
		}
	}
	computePorf(gi, act);
	noteEventTime(gi, ev.ctid);
	if (isReadKind(ev.kind)) {
		if ((unsigned)ev.ctid >= nReads.size())
			nReads.resize(ev.ctid + 1, 0);
		nReads[ev.ctid]++;
	}
	if (ev.kind == TK_WRITE || ev.kind == TK_RMWW) {
		if ((unsigned)ev.ctid >= nWrites.size())
			nWrites.resize(ev.ctid + 1, 0);
		nWrites[ev.ctid]++;
		if ((unsigned)ev.ctid >= iterWrote.size())
			iterWrote.resize(ev.ctid + 1, 3);
		/* GenMC: an exchange that writes the value it read has no
		 * effect (we extend this to every fetch-and-op) */
		bool fai = isFaiEvent(gi);
		ModelAction *rf = act->get_reads_from();
		if (nkeys(ev.ctid) > 0)
			noteWindowWrite(ev.ctid, act);
		if (!(fai && rf && rf->get_write_value() == act->get_write_value())) {
			iterWrote[ev.ctid] |= fai ? 1 : 3;
			if ((unsigned)ev.ctid >= nEff.size()) {
				nEff.resize(ev.ctid + 1, 0);
				nEffNonFai.resize(ev.ctid + 1, 0);
			}
			nEff[ev.ctid]++;
			if (!fai)
				nEffNonFai[ev.ctid]++;
		}
	}
	if (curNew && (ev.kind == TK_WRITE || ev.kind == TK_RMWW) && !pruned)
		calcRevisits(gi, act);
	if (atomicityViolation)
		prune("RMW atomicity violation");
	curGi = -1;
}

void TrustDriver::computePorf(int gi, ModelAction *act)
{
	TFrame *f = top();
	TEvent &ev = f->graph[gi];
	int *v = &porf[gi * nthreadsCap];
	for (int i = 0;i < nthreadsCap;i++)
		v[i] = -1;
	if (ev.kind == TK_NAWRITE) {
		if (ev.idx >= 0) {
			int pgi = eventIndexFor(ev.ctid, ev.idx);
			if (pgi >= 0)
				for (int i = 0;i < nthreadsCap;i++)
					v[i] = porf[pgi * nthreadsCap + i];
		}
		return;
	}
	/* program order */
	int pgi = ev.idx > 0 ? eventIndexFor(ev.ctid, ev.idx - 1) : createGi[ev.ctid];
	if (pgi >= 0)
		merge(v, pgi);
	/* reads-from */
	if (isReadKind(ev.kind) && ev.rf != TRUST_NONE) {
		int wgi = findStamp(ev.rf);
		if (wgi >= 0)
			merge(v, wgi);
	}
	/* join: the child's last event */
	if (act->is_thread_join()) {
		Thread *child = act->get_thread_operand();
		int cct = ctidOf(child->get_id());
		if (cct >= 0 && nextIdx[cct] > 0) {
			int cgi = eventIndexFor(cct, nextIdx[cct] - 1);
			if (cgi >= 0)
				merge(v, cgi);
		}
	}
	ASSERT(ev.ctid < nthreadsCap);	/* growThreads at creation */
	if (v[ev.ctid] < ev.idx)
		v[ev.ctid] = ev.idx;
}

/** Make room in the porf views for canonical ids below need: the stride
 *  doubles (review round 2, finding 17: programs that create more than 62
 *  threads in one execution, even one at a time, used to abort). */
void TrustDriver::growThreads(int need)
{
	if (need <= nthreadsCap)
		return;
	int ncap = nthreadsCap;
	while (ncap < need)
		ncap *= 2;
	unsigned int rows = porf.size() / nthreadsCap;
	PVec<int> &np = scratchPorf;
	np.clear();
	np.resize(rows * ncap, -1);
	for (unsigned int r = 0;r < rows;r++)
		for (int i = 0;i < nthreadsCap;i++)
			np[r * ncap + i] = porf[r * nthreadsCap + i];
	porf.copy_from(np);
	nthreadsCap = ncap;
}

void TrustDriver::merge(int *v, int gi)
{
	int *o = &porf[gi * nthreadsCap];
	for (int i = 0;i < nthreadsCap;i++)
		if (o[i] > v[i])
			v[i] = o[i];
}

/** Is graph event gi in the porf view? */
bool TrustDriver::porfContains(const int *view, int gi) const
{
	const TEvent &ev = stack[stack.size() - 1]->graph[gi];
	if (ev.kind == TK_NAWRITE) {
		/* An NA store sits between its thread's events idx and idx+1, and
		 * replay re-executes it whenever event idx is kept (review C6). */
		if (ev.ctid == TRUST_INIT_CTID)
			return true;
		return view[ev.ctid] >= ev.idx;
	}
	return view[ev.ctid] >= ev.idx;
}

void TrustDriver::onThreadCreate(ModelAction *act, Thread *child)
{
	TFrame *f = top();
	int rt = id_to_int(child->get_id());
	ASSERT(curGi >= 0);
	TEvent &ev = f->graph[curGi];
	int ctid;
	if (ev.child != TRUST_NONE) {
		ctid = ev.child;
	} else {
		ctid = allocCtid();
		ev.child = ctid;
		if (ctid >= f->nextctid)
			f->nextctid = ctid + 1;
		c2rt.resize(f->nextctid, -1);
		nextIdx.resize(f->nextctid, 0);
		createGi.resize(f->nextctid, -1);
		buildThreadIndex();
	}
	growThreads(ctid + 1);
	if (rt >= (int)rt2c.size())
		rt2c.resize(rt + 1, -1);
	rt2c[rt] = ctid;
	c2rt[ctid] = rt;
	createGi[ctid] = curGi;
}

void TrustDriver::onNAWrite(ModelAction *w, thread_id_t storetid)
{
	TFrame *f = top();
	int ctid = ctidOf(storetid);
	if (ctid < 0)
		ctid = TRUST_INIT_CTID;
	/* Which event of the storing thread precedes the store? */
	int k = -1;
	if (ctid != TRUST_INIT_CTID) {
		modelclock_t storeclock = w->get_seq_number();
		int gi = giOfAction(execActBySeq(storeclock));
		if (gi >= 0)
			k = f->graph[gi].idx;
		else
			k = nextIdx[ctid] - 1;
	}
	uintptr_t loc = (uintptr_t)w->get_location();
	/* The store is materialized while an atomic access to its location
	 * is processed, and that access bound the location's class. */
	int lc = lookupLcid(loc);
	if (lc == 0) {
		lc = nextLcid++;
		bindLcid(loc, lc);
	}
	/* Recorded already?  Matched by structure (thread, preceding event,
	 * location class), not by address: addresses move between
	 * executions. */
	int gi = -1;
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (ev.kind == TK_NAWRITE && ev.ctid == ctid && ev.idx == k && ev.lcid == lc && execAct[i] == NULL) {
			gi = i;
			break;
		}
	}
	if (gi < 0) {
		TEvent ev;
		memset(&ev, 0, sizeof(ev));
		ev.ctid = ctid;
		ev.idx = k;
		ev.stamp = f->nextstamp++;
		ev.kind = TK_NAWRITE;
		ev.atype = NONATOMIC_WRITE;
		ev.mo = memory_order_relaxed;
		ev.revisitable = 1;
		ev.loc = loc;
		ev.lcid = lc;
		ev.rf = TRUST_NONE;
		ev.child = TRUST_NONE;
		ev.value = w->get_value();
		f->graph.push_back(ev);
		gi = f->graph.size() - 1;
		execAct.push_back(NULL);
		porf.resize(f->graph.size() * nthreadsCap, -1);
	}
	f->graph[gi].loc = loc;
	execAct[gi] = w;
	naActs.push_back(w);
	naGis.push_back(gi);
	computePorf(gi, w);
}

static unsigned int addrSlot(uintptr_t a, unsigned int cap)
{
	uint64_t x = (uint64_t)a;
	x ^= x >> 33;
	x *= 0xff51afd7ed558ccdULL;
	x ^= x >> 29;
	return (unsigned int)x & (cap - 1);
}

int TrustDriver::lookupLcid(uintptr_t addr) const
{
	unsigned int cap = locTab.size();
	for (unsigned int j = addrSlot(addr, cap);locTab[j].addr;j = (j + 1) & (cap - 1))
		if (locTab[j].addr == addr)
			return locTab[j].lcid;
	return 0;
}

/** Bind addr to a location class for the rest of this execution (an
 *  address reused for another location is rebound). */
void TrustDriver::bindLcid(uintptr_t addr, int lcid)
{
	if (addr == 0)
		return;
	if (2 * (locCount + 1) > locTab.size()) {
		PVec<TLocEnt> old;
		old.copy_from(locTab);
		TLocEnt none = { 0, 0 };
		locTab.clear();
		locTab.resize(old.size() * 2, none);
		locCount = 0;
		for (unsigned int i = 0;i < old.size();i++)
			if (old[i].addr)
				bindLcid(old[i].addr, old[i].lcid);
	}
	unsigned int cap = locTab.size();
	unsigned int j = addrSlot(addr, cap);
	while (locTab[j].addr && locTab[j].addr != addr)
		j = (j + 1) & (cap - 1);
	if (!locTab[j].addr)
		locCount++;
	locTab[j].addr = addr;
	locTab[j].lcid = lcid;
}

/** An SC consistency search exceeded its step limit (-S); the check is
 *  answered "inconsistent", so the exploration may miss executions. */
void TrustDriver::noteScGiveUp(const char *what)
{
	if (numScGiveUp == 0 || model->params.verbose >= 1)
		model_print("TruSt: WARNING: SC consistency search gave up after %d steps; %s, "
								"so exploration is incomplete (see -S)\n", model->params.trustsclimit, what);
	numScGiveUp++;
}

/** A recorded event did not reappear in its replay: the replay is not the
 *  graph that was planned.  Report it and count the execution. */
void TrustDriver::noteLost(const char *what, int gi)
{
	if (!lostThisExec)
		numLost++;
	lostThisExec = true;
	if (model->params.verbose >= 1) {
		const TEvent &ev = top()->graph[gi];
		model_print("TruSt: REPLAY LOST %s: #%d T%d.%d %s (execution %d)\n", what, ev.stamp, ev.ctid,
								ev.idx, kindStr(ev.kind), numComplete + numBlocked + numPruned + numBuggy + 1);
	}
}

ModelAction * TrustDriver::execActBySeq(modelclock_t seq) const
{
	if (seq < seqR.size() && seqR[seq] >= 0)
		return execAct[seqR[seq]];
	return NULL;
}

/* ------------------------------------------------------------------ */
/* Reads                                                                */
/* ------------------------------------------------------------------ */

ModelAction * TrustDriver::chooseRF(ModelAction *read, SnapVector<ModelAction *> *feasible)
{
	TFrame *f = top();
	if (curGi < 0 || pruned)
		return feasible->size() ? (*feasible)[0] : NULL;
	TEvent &ev = f->graph[curGi];
	if (!curNew) {
		/* replay: the recorded source must be feasible */
		for (unsigned int i = 0;i < feasible->size();i++) {
			ModelAction *w = (*feasible)[i];
			int wgi = giOfWrite(w);
			if (wgi >= 0 && f->graph[wgi].stamp == ev.rf)
				return w;
		}
		if (model->params.verbose >= 3) {
			model_print("TruSt: read #%d wants #%d; feasible:", ev.stamp, ev.rf);
			for (unsigned int i = 0;i < feasible->size();i++) {
				int wgi = giOfWrite((*feasible)[i]);
				model_print(" #%d", wgi >= 0 ? f->graph[wgi].stamp : -1);
			}
			model_print("\n");
		}
		{
			int wgi = findStamp(ev.rf);
			if (wgi >= 0 && f->graph[wgi].kind == TK_NAWRITE && execAct[wgi] == NULL)
				noteLost("recorded plain store never materialized", wgi);
		}
		prune("recorded reads-from is not consistent");
		return NULL;
	}
	TAnnot an = curAnnot;
	/* new read: default = the feasible write with the largest stamp;
	 * every other feasible write is explored later */
	int best = -1;
	ModelAction *bestw = NULL;
	for (unsigned int i = 0;i < feasible->size();i++) {
		ModelAction *w = (*feasible)[i];
		int wgi = giOfWrite(w);
		if (wgi < 0) {
			model_print("TruSt: unknown write in candidate set\n");
			continue;
		}
		if (best < 0 || f->graph[wgi].stamp > f->graph[best].stamp) {
			best = wgi;
			bestw = w;
		}
	}
	if (best < 0) {
		prune("no feasible write");
		return NULL;
	}
	for (unsigned int i = 0;i < feasible->size();i++) {
		int wgi = giOfWrite((*feasible)[i]);
		if (wgi < 0 || wgi == best)
			continue;
		if (an.pred && !annotHolds(an, (*feasible)[i]->get_write_value())) {
			/* the value blocks the thread: explore it only if no
			 * other candidate is mo-after it (GenMC keeps the
			 * co-maximal store) */
			bool maximal = true;
			for (unsigned int j = 0;j < feasible->size() && maximal;j++)
				if (j != i && exec->get_mo_graph()->checkReachable((*feasible)[i], (*feasible)[j]))
					maximal = false;
			if (!maximal)
				continue;
		}
		TWork w;
		w.kind = TW_READALT;
		w.rstamp = ev.stamp;
		w.wstamp = f->graph[wgi].stamp;
		w.view = NULL;
		w.nview = 0;
		f->work.push_back(w);
	}
	ev.rf = f->graph[best].stamp;
	return bestw;
}

void TrustDriver::setSpinAnnot(thread_id_t tid, int pred, int64_t c, int bits)
{
	int ct = ctidOf(tid);
	if (ct < 0)
		return;
	if ((unsigned)ct >= annot.size()) {
		TAnnot none = { 0, 0, 0, -1 };
		annot.resize(ct + 1, none);
	}
	annot[ct].idx = (unsigned)ct < nextIdx.size() ? nextIdx[ct] : -1;
	annot[ct].pred = pred;
	annot[ct].c = c;
	annot[ct].bits = bits;
}

bool TrustDriver::spinOverBound(thread_id_t tid)
{
	int c = ctidOf(tid);
	if (c < 0 || (unsigned)c >= nextIdx.size())
		return false;
	int lim = model->params.trustbound / 10;
	if (lim < 1)
		lim = 1;
	if (nextIdx[c] < lim)
		return false;
	if (!bounded && !cutoff && numBounded == 0)
		model_print("TruSt: WARNING: thread exceeded %d events in a loop (non-terminating?); "
								"it is blocked there and the execution counted as cut off, so "
								"exploration is incomplete (see -b)\n", lim);
	cutoff = true;
	return true;
}

bool TrustDriver::annotHolds(const TAnnot &a, uint64_t v)
{
	uint64_t mask = a.bits >= 64 ? ~(uint64_t)0 : (((uint64_t)1) << a.bits) - 1;
	uint64_t uv = v & mask, uc = (uint64_t)a.c & mask;
	int sh = 64 - (a.bits >= 64 ? 64 : a.bits);
	int64_t sv = (int64_t)(uv << sh) >> sh, sc = (int64_t)(uc << sh) >> sh;
	switch (a.pred) {
	case 32: return uv == uc;	/* ICMP_EQ */
	case 33: return uv != uc;
	case 34: return uv > uc;	/* unsigned */
	case 35: return uv >= uc;
	case 36: return uv < uc;
	case 37: return uv <= uc;
	case 38: return sv > sc;	/* signed */
	case 39: return sv >= sc;
	case 40: return sv < sc;
	case 41: return sv <= sc;
	default: return true;
	}
}

bool TrustDriver::spinIterationWrote(thread_id_t tid)
{
	int c = ctidOf(tid);
	if (c < 0)
		return true;
	if ((unsigned)c >= iterWrote.size())
		iterWrote.resize(c + 1, 3);
	bool w = iterWrote[c] != 0;
	iterWrote[c] = 0;
	return w;
}

/** Is the event part of a fetch-and-op or exchange (not a CAS)? */
bool TrustDriver::isFaiEvent(int gi) const
{
	const TFrame *f = stack[stack.size() - 1];
	const TEvent &ev = f->graph[gi];
	if (ev.kind == TK_RMWW) {
		int rgi = eventIndexFor(ev.ctid, ev.idx - 1);
		return rgi >= 0 && f->graph[rgi].atype == ATOMIC_RMWR;
	}
	return ev.kind == TK_RMWR && ev.atype == ATOMIC_RMWR;
}

int TrustDriver::effWriteCount(thread_id_t tid, bool nonFaiOnly) const
{
	int c = ctidOf(tid);
	const PVec<int> &v = nonFaiOnly ? nEffNonFai : nEff;
	return (c < 0 || (unsigned)c >= v.size()) ? 0 : v[c];
}

void TrustDriver::setZneStart(thread_id_t tid, int start)
{
	int c = ctidOf(tid);
	if (c < 0)
		return;
	if ((unsigned)c >= zneStart.size())
		zneStart.resize(c + 1, -1);
	zneStart[c] = start;
}

int TrustDriver::writeCount(thread_id_t tid) const
{
	return effWriteCount(tid, false);
}

int TrustDriver::readCount(thread_id_t tid) const
{
	int c = ctidOf(tid);
	return (c < 0 || (unsigned)c >= nReads.size()) ? 0 : nReads[c];
}

/** The program's clocks must not depend on the physical schedule, or
 *  replays diverge (review round 2, finding 9).  The time a thread sees
 *  is a function of the graph: a Lamport clock along porf (which contains
 *  hb), 1 us per event (evTime, endAction), plus 1 us per call since its
 *  last event, to keep each thread's clock strictly increasing, and at
 *  least the deadline of each timeout or sleep (timePasses).  Offsets from
 *  the real clocks when exploration began, so dates look plausible.  It
 *  used to be 1 ms per event in the porf-prefix, so a signalled
 *  cv.wait_for(5ms) always seemed to time out (review round 3, finding
 *  21), and a sleep's floor did not carry over to the threads that
 *  synchronized with it (finding 20). */
uint64_t TrustDriver::virtualTime(thread_id_t tid, clockid_t clk, bool peek)
{
	bool real = clk == CLOCK_REALTIME || clk == CLOCK_REALTIME_COARSE ||
		clk == CLOCK_TAI || clk == CLOCK_REALTIME_ALARM;
	uint64_t base = real ? vtBaseReal : vtBaseMono;
	int c = ctidOf(tid);
	if (c < 0)
		return base;
	int gi = -1;
	if ((unsigned)c < nextIdx.size() && nextIdx[c] > 0)
		gi = eventIndexFor(c, nextIdx[c] - 1);
	else if ((unsigned)c < createGi.size())
		gi = createGi[c];
	uint64_t t = 0;
	if (gi >= 0 && (unsigned)gi < evTime.size())
		t = evTime[gi];
	if ((unsigned)c >= vtLast.size())
		vtLast.resize(c + 1, 0);
	if (t <= vtLast[c])
		t = vtLast[c] + (peek ? 0 : 1000);
	if (!peek)
		vtLast[c] = t;
	return base + t;
}

/** The time of event gi of thread c (see virtualTime): 1 us after the
 *  latest of its thread's clock and the events in its porf-prefix. */
void TrustDriver::noteEventTime(int gi, int c)
{
	uint64_t t = (unsigned)c < vtLast.size() ? vtLast[c] : 0;
	const int *v = &porf[gi * nthreadsCap];
	for (int i = 0;i < nthreadsCap;i++) {
		if (i == c || v[i] < 0)
			continue;
		int gj = eventIndexFor(i, v[i]);
		if (gj >= 0 && (unsigned)gj < evTime.size() && evTime[gj] > t)
			t = evTime[gj];
	}
	t += 1000;
	if (evTime.size() <= (unsigned)gi)
		evTime.resize(gi + 1, 0);
	evTime[gi] = t;
	if ((unsigned)c >= vtLast.size())
		vtLast.resize(c + 1, 0);
	vtLast[c] = t;
}

void TrustDriver::timePasses(thread_id_t tid, uint64_t mono)
{
	int c = ctidOf(tid);
	if (c < 0 || mono <= vtBaseMono)
		return;
	if ((unsigned)c >= vtLast.size())
		vtLast.resize(c + 1, 0);
	if (mono - vtBaseMono > vtLast[c])
		vtLast[c] = mono - vtBaseMono;
}

TrustDriver::TTimeout * TrustDriver::timeoutOf(int c)
{
	if (c < 0)
		return NULL;
	if ((unsigned)c >= to.size()) {
		TTimeout none;
		memset(&none, 0, sizeof(none));
		to.resize(c + 1, none);
	}
	return &to[c];
}

PVec<TrustDriver::TKey> & TrustDriver::keysOf(int c)
{
	while (toKeys.size() <= (unsigned)c)
		toKeys.push_back(NULL);
	if (toKeys[c] == NULL)
		toKeys[c] = new PVec<TKey>();
	return *toKeys[c];
}

PVec<TrustDriver::TWin> & TrustDriver::winOf(int c)
{
	while (toWin.size() <= (unsigned)c)
		toWin.push_back(NULL);
	if (toWin[c] == NULL)
		toWin[c] = new PVec<TWin>();
	return *toWin[c];
}

static uint64_t plain_value(uintptr_t loc, int size)
{
	switch (size) {
	case 1: return *(volatile uint8_t *)loc;
	case 2: return *(volatile uint16_t *)loc;
	case 4: return *(volatile uint32_t *)loc;
	default: return *(volatile uint64_t *)loc;
	}
}

/** Record a first write to loc in thread c's window; false if the
 *  location is already there. */
bool TrustDriver::winAdd(int c, uintptr_t loc, uint64_t before, uint64_t last, int psize)
{
	TTimeout *t = timeoutOf(c);
	PVec<TWin> &w = winOf(c);
	for (unsigned int i = 0;i < w.size();i++)
		if (w[i].loc == loc && w[i].psize == psize) {
			if (!psize)
				w[i].last = last;
			return false;
		}
	if (w.size() >= TO_MAX) {
		if (psize || before != last)
			t->dirty = true;	/* too much to tell: an effect */
		return true;
	}
	TWin e;
	e.loc = loc;
	e.before = before;
	e.last = last;
	e.psize = psize;
	w.push_back(e);
	return true;
}

/** An atomic write of thread c (see TTimeout). */
void TrustDriver::noteWindowWrite(int c, ModelAction *act)
{
	TTimeout *t = timeoutOf(c);
	if (t->dirty)
		return;
	uintptr_t loc = (uintptr_t)act->get_location();
	uint64_t v = act->get_write_value();
	PVec<TWin> &w = winOf(c);
	for (unsigned int i = 0;i < w.size();i++)
		if (w[i].loc == loc && !w[i].psize) {
			w[i].last = v;
			return;
		}
	uint64_t before;
	if (act->is_rmw() && act->get_reads_from() != NULL)
		before = act->get_reads_from()->get_write_value();
	else {
		/* what the location held: the latest write to it, by any thread
		 * (round 4, finding 1: the thread's own previous store, so a
		 * loop re-storing a value another thread overwrote in between
		 * counted as no effect and blocked for good) */
		ModelAction *prev = exec->prev_write(act);
		if (prev == NULL) {
			t->dirty = true;
			return;
		}
		before = prev->get_write_value();
	}
	winAdd(c, loc, before, v, 0);
}

void TrustDriver::notePlainStore(thread_id_t tid, const void *addr, int size)
{
	int c = ctidOf(tid);
	if (c < 0 || nkeys(c) == 0)
		return;	/* no timeout yet: nothing to compare with */
	TTimeout *t = timeoutOf(c);
	if (t->dirty)
		return;
	uintptr_t loc = (uintptr_t)addr;
	/* the thread's own stack (above this frame) holds its locals, e.g.
	 * the deadline a timed wait computes from the clock each time:
	 * private, no effect others can see */
	uintptr_t sp = (uintptr_t)__builtin_frame_address(0);
	if (loc >= sp && loc - sp < ((uintptr_t)64 << 20))
		return;
	PVec<TWin> &w = winOf(c);
	for (unsigned int i = 0;i < w.size();i++)
		if (w[i].loc == loc && w[i].psize == size)
			return;
	uint64_t v = plain_value(loc, size);
	winAdd(c, loc, v, v, size);
}

bool TrustDriver::iterationEffective(thread_id_t tid) const
{
	int c = ctidOf(tid);
	if (c < 0 || (unsigned)c >= to.size())
		return true;
	if (to[c].dirty)
		return true;
	if ((unsigned)c >= toWin.size() || toWin[c] == NULL)
		return false;
	const PVec<TWin> &w = *toWin[c];
	for (unsigned int i = 0;i < w.size();i++) {
		uint64_t now = w[i].psize ? plain_value(w[i].loc, w[i].psize) : w[i].last;
		if (w[i].before != now)
			return true;
	}
	return false;
}

int TrustDriver::timeoutCheck(thread_id_t tid, const void *loc, const TrustMark &mark)
{
	int c = ctidOf(tid);
	if (c < 0 || (unsigned)c >= to.size() || mark.eff || nkeys(c) == 0)
		return 0;
	const TTimeout &t = to[c];
	const PVec<TKey> &keys = *toKeys[c];
	unsigned int k = 0;
	while (k < keys.size() && (keys[k].loc != (uintptr_t)loc || keys[k].site != mark.site))
		k++;
	if (k == keys.size())
		return 0;	/* not a repeat */
	int limit = model->params.trusttimeouts;
	if (mark.repeats > limit)
		limit = mark.repeats;
	limit += t.extra;
	if (keys[k].count < limit)
		return 0;
	/* A loop that read nothing atomically since its first timeout waits
	 * for nothing a write could change (e.g. a sleep loop with a plain
	 * counter): blocking would only lose its continuation.  It runs on,
	 * up to the event bound. */
	if (readCount(tid) == t.reads0)
		return spinOverBound(tid) ? 2 : 0;
	return 1;
}

void TrustDriver::noteTimeout(thread_id_t tid, const void *loc, const TrustMark &mark)
{
	int c = ctidOf(tid);
	if (c < 0)
		return;
	bool eff = iterationEffective(tid);
	TTimeout *t = timeoutOf(c);
	PVec<TKey> &keys = keysOf(c);
	if (eff) {
		keys.clear();
		t->extra = 0;
		t->resumes = 0;
	}
	if (keys.size() == 0) {
		t->start = mark.start;
		t->reads0 = mark.reads;
	}
	unsigned int k = 0;
	while (k < keys.size() && (keys[k].loc != (uintptr_t)loc || keys[k].site != mark.site))
		k++;
	if (k == keys.size()) {
		if (k >= TO_MAX) {
			/* too many call sites to tell an iteration: start over */
			keys.clear();
			t->start = mark.start;
			t->reads0 = mark.reads;
			k = 0;
		}
		TKey e;
		e.loc = (uintptr_t)loc;
		e.site = mark.site;
		e.count = 0;
		keys.push_back(e);
	}
	keys[k].count++;
	winOf(c).clear();
	t->dirty = false;
}

bool TrustDriver::timeoutMayPass(ModelAction *act)
{
	int c = ctidOf(act->get_tid());
	if (c < 0)
		return true;
	if (eventIndexFor(c, nextIdx[c]) >= 0)
		return true;	/* replay: the recorded execution went on */
	return (unsigned)c < to.size() && to[c].grant;
}

bool TrustDriver::timeoutMayResume(thread_id_t tid)
{
	int c = ctidOf(tid);
	if (c < 0 || (unsigned)c >= to.size())
		return false;
	int lim = model->params.trustbound / 10;
	if (lim < 1)
		lim = 1;
	if (nextIdx[c] < lim)
		return true;
	if (!cutoff && !timeoutCutWarned) {
		model_print("TruSt: WARNING: a retry loop kept timing out with nothing changing until its "
								"thread passed %d events: the program hangs there (deadlock or livelock), "
								"or the loop gives up only after more timeouts; it is cut off, so "
								"exploration is incomplete (see -b)\n", lim);
		timeoutCutWarned = true;
	}
	cutoff = true;
	return false;
}

void TrustDriver::timeoutResumed(thread_id_t tid)
{
	TTimeout *t = timeoutOf(ctidOf(tid));
	if (t == NULL)
		return;
	/* (also in a replay, as when it was resumed) */
	t->grant = false;
	t->resumes++;
	/* doubling: a long bounded loop needs few resumes */
	t->extra += model->params.trusttimeouts << (t->resumes < 20 ? t->resumes - 1 : 20);
}

modelclock_t TrustDriver::timeoutRegionStart(thread_id_t tid) const
{
	int c = ctidOf(tid);
	return (c < 0 || (unsigned)c >= to.size() || nkeys(c) == 0) ? 0 : to[c].start;
}

bool TrustDriver::zneMayPass(ModelAction *act)
{
	TFrame *f = top();
	int c = ctidOf(act->get_tid());
	if (c < 0)
		return true;
	if (eventIndexFor(c, nextIdx[c]) >= 0)
		return true;	/* replay: the recorded execution passed (even if
				   the access that let it pass was cut away: see
				   doc/genmc-mode.md, FAI ZNE) */
	if ((unsigned)c < zneStart.size() && zneStart[c] >= 0) {
		/* the loop's own counter: a non-FAI write since its iteration began */
		if (effWriteCount(act->get_tid(), true) != zneStart[c])
			return true;
	} else if ((unsigned)c < iterWrote.size() && (iterWrote[c] & 2))
		return true;
	int inc = -1;
	for (int i = nextIdx[c] - 1;i >= 0 && inc < 0;i--) {
		int gi = eventIndexFor(c, i);
		if (gi >= 0 && f->graph[gi].kind == TK_RMWW)
			inc = gi;
	}
	if (inc < 0 || !isFaiEvent(inc) || execAct[inc] == NULL)
		return true;
	ModelAction *incAct = execAct[inc];
	void *loc = incAct->get_location();
	if (loc != (void *)(uintptr_t)act->get_value())
		return true;
	/* no other write since the FAI (the loop may be rotated, so the
	 * FAI can precede the iteration's start) */
	for (int i = f->graph[inc].idx + 1;i < nextIdx[c];i++) {
		int gi = eventIndexFor(c, i);
		if (gi >= 0 && isWriteKind(f->graph[gi].kind) && !isFaiEvent(gi))
			return true;
	}
	for (unsigned int gi = 0;gi < f->graph.size();gi++) {
		ModelAction *a = execAct[gi];
		int k = f->graph[gi].kind;
		if (a == NULL || k == TK_FENCE || k == TK_OTHER || a->get_location() != loc)
			continue;
		if (isFaiEvent(gi))
			continue;
		if (!a->happens_before(incAct))
			return true;
	}
	return false;
}

void TrustDriver::noteAtomicityViolation()
{
	atomicityViolation = true;
}

void TrustDriver::prune(const char *why)
{
	if (!pruned && model->params.verbose >= 2)
		model_print("TruSt: abandoning execution: %s\n", why);
	pruned = true;
}

/** Add graph event gi to the SC checker (RMW write parts are merged into
 *  their read part's action and are skipped). */
static bool scRelevantKind(int k)
{
	return k == TK_READ || k == TK_RMWR || k == TK_WRITE || k == TK_NAWRITE || k == TK_FENCE;
}

bool TrustDriver::scFeasible(ModelAction *read, ModelAction *rf, ClockVector *acqcv)
{
	TFrame *f = top();
	/* without SC events psc is empty: nothing to check (cheap test; the
	 * check below is linear in the graph) */
	if (scEvents == 0 && !read->is_seqcst())
		return true;
	sc->reset();
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (execAct[i] == NULL || (int)i == curGi || !scRelevantKind(ev.kind))
			continue;
		ClockVector *pcv = NULL;
		if (ev.kind == TK_NAWRITE) {
			ModelAction *p = execActBySeq(execAct[i]->get_seq_number());
			if (p != NULL)
				pcv = p->get_cv();
		}
		bool readOnly = false;
		if (ev.kind == TK_RMWR) {
			int wp = eventIndexFor(ev.ctid, ev.idx + 1);
			readOnly = wp < 0 || execAct[wp] == NULL || f->graph[wp].kind != TK_RMWW;
		}
		sc->addEvent(execAct[i], pcv, readOnly);
	}
	sc->addPending(read, read->get_cv(), acqcv, rf);
	if (!sc->hasSC())
		return true;
	bool ok = sc->consistent();
	if (sc->gaveUp())
		noteScGiveUp("a candidate write of a read is not explored");
	return ok;
}

/* ------------------------------------------------------------------ */
/* Backward revisits                                                    */
/* ------------------------------------------------------------------ */

/** Kept set of a backward revisit of the read with stamp rstamp by a
 *  write whose porf view is wview. */
bool TrustDriver::inKept(int gi, int rstamp, const int *wview) const
{
	const TEvent &ev = stack[stack.size() - 1]->graph[gi];
	return ev.stamp <= rstamp || porfContains(wview, gi);
}

static bool hbBefore(ModelAction *a, int akind, ModelAction *b, int bkind)
{
	if (a == b)	/* the two halves of one RMW */
		return akind == TK_RMWR && bkind == TK_RMWW;
	return a->happens_before(b);
}

/** The write to loc that a deterministic consistent coherence order of
 *  the kept graph places last (largest-stamp sink of the coherence
 *  constraints among kept events). */
/** Collect the kept writes (scratchW) and reads (scratchR) to loc, and
 *  map every kept write's graph index to its index in scratchW
 *  (scratchGrp, -1 for other events). */
void TrustDriver::collectKept(uintptr_t loc, int rstamp, const int *wview)
{
	TFrame *f = top();
	PVec<int> &W = scratchW, &R = scratchR, &G = scratchGrp;
	W.clear();
	R.clear();
	G.resize(f->graph.size(), -1);
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		G[i] = -1;
		if (execAct[i] == NULL || (uintptr_t)execAct[i]->get_location() != loc)
			continue;
		if ((int)i == revWrite || f->graph[i].stamp == rstamp || !inKept(i, rstamp, wview))
			continue;
		if (isWriteKind(ev.kind)) {
			G[i] = W.size();
			W.push_back(i);
		} else if (isReadKind(ev.kind))
			R.push_back(i);
	}
}

/** Coherence among the kept events forces a kept write after write agi
 *  (or agi is not kept): then agi is not the co-maximal kept write, in
 *  any consistent coherence order, so maxKeptWrite cannot return it.  The
 *  rules are those of maxKeptWrite (CoWW, CoWR, CoRW, CoRR, RMW); checked
 *  for one write, this is linear in the kept accesses to loc. */
bool TrustDriver::keptWriteNotMax(int agi, uintptr_t loc, int rstamp, const int *wview)
{
	TFrame *f = top();
	if (agi < 0 || agi == revWrite || execAct[agi] == NULL || !inKept(agi, rstamp, wview) ||
			(uintptr_t)execAct[agi]->get_location() != loc)
		return true;
	collectKept(loc, rstamp, wview);
	PVec<int> &W = scratchW, &R = scratchR, &G = scratchGrp;
	int a = G[agi];
	int sa = f->graph[agi].stamp;
	/* sources: the write and its readers; targets: the other writes and
	 * the readers of other kept writes */
	for (int si = -1;si < (int)R.size();si++) {
		int x = si < 0 ? agi : R[si];
		if (si >= 0 && f->graph[x].rf != sa)
			continue;
		ModelAction *X = execAct[x];
		int kx = f->graph[x].kind;
		for (unsigned int b = 0;b < W.size();b++)
			if ((int)b != a && hbBefore(X, kx, execAct[W[b]], f->graph[W[b]].kind))
				return true;
		for (unsigned int j = 0;j < R.size();j++) {
			int y = R[j];
			int wy = findStamp(f->graph[y].rf);
			if (y == x || wy < 0 || G[wy] < 0 || G[wy] == a)
				continue;
			if (hbBefore(X, kx, execAct[y], f->graph[y].kind))
				return true;
		}
	}
	return false;
}

/** The write to loc that a deterministic consistent coherence order of
 *  the kept graph places last (largest-stamp sink of the coherence
 *  constraints among kept events). */
int TrustDriver::maxKeptWrite(uintptr_t loc, int rstamp, const int *wview)
{
	TFrame *f = top();
	PVec<int> &W = scratchW, &R = scratchR, &out = scratchOut, &G = scratchGrp;
	/* With SC events, a deterministic consistent co must be searched
	 * for (TruSt's GetConsCO); events are fed in structural order. */
	{
		PVec<int> &K = scratchK;
		K.clear();
		for (unsigned int i = 0;i < f->graph.size();i++) {
			if (execAct[i] == NULL || (int)i == revWrite || f->graph[i].stamp == rstamp ||
					!scRelevantKind(f->graph[i].kind) || !inKept(i, rstamp, wview))
				continue;
			unsigned int p = K.size();
			K.push_back(i);
			while (p > 0 && eventLess(i, K[p - 1])) {
				K[p] = K[p - 1];
				p--;
			}
			K[p] = i;
		}
		sc->reset();
		for (unsigned int k = 0;k < K.size();k++) {
			ClockVector *pcv = NULL;
			if (f->graph[K[k]].kind == TK_NAWRITE) {
				ModelAction *p = execActBySeq(execAct[K[k]]->get_seq_number());
				if (p != NULL)
					pcv = p->get_cv();
			}
			/* an RMW whose write part is not kept (the revisiting
			 * write itself) is only a read here */
			bool readOnly = false;
			if (f->graph[K[k]].kind == TK_RMWR) {
				int wp = eventIndexFor(f->graph[K[k]].ctid, f->graph[K[k]].idx + 1);
				readOnly = wp < 0 || wp == revWrite || !inKept(wp, rstamp, wview) ||
									 f->graph[wp].kind != TK_RMWW;
			}
			sc->addEvent(execAct[K[k]], pcv, readOnly);
		}
		if (sc->hasSC()) {
			if (!sc->consistent()) {
				if (sc->gaveUp())
					noteScGiveUp("a backward revisit is not explored");
				else
					model_print("TruSt: kept graph is not consistent (bug)\n");
				return -1;
			}
			ModelAction *m = sc->coMax((void *)loc);
			if (m == NULL)
				return -1;
			int g = giOfWrite(m);
			/* a merged RMW action maps to its write part */
			return g;
		}
	}
	collectKept(loc, rstamp, wview);
	/* Group of a kept access: the write itself, or the write a read reads
	 * (-1: reads a write that is not kept).
	 *
	 * RMW atomicity makes a write w and the chain of RMWs u1, u2, ... that
	 * read it (u1 reads w, u2 reads u1, ...) one block, contiguous in
	 * coherence: nothing is placed between w and u1.  So a write is
	 * co-maximal only if it is the last of its block and no access of the
	 * block's groups happens before an access of another block's group:
	 * CoWW (write, write), CoWR (write, read of b), CoRW (read of a,
	 * write), CoRR (read of a, read of b); every such edge places the
	 * whole block before the other write.  (Propagating only whether a
	 * write has some successor misses, e.g., a write x of another thread
	 * after w = init when u1 reads init and u2 reads u1: x is after u2.)
	 * Quadratic in the kept accesses. */
	unsigned int nw = W.size(), ne = nw + R.size();
	out.clear();
	out.resize(nw, 0);
	PVec<int> &grp = scratchK;
	grp.clear();
	grp.resize(ne, -1);
	for (unsigned int i = 0;i < ne;i++) {
		if (i < nw) {
			grp[i] = i;
		} else {
			int wy = findStamp(f->graph[R[i - nw]].rf);
			grp[i] = wy >= 0 ? G[wy] : -1;
		}
	}
	/* blk: the first write of the block (follow RMW reads-from back) */
	PVec<int> par, blk;
	par.resize(nw, -1);
	blk.resize(nw, -1);
	for (unsigned int u = 0;u < nw;u++) {
		if (f->graph[W[u]].kind != TK_RMWW)
			continue;
		/* the read part is the previous event of the same thread */
		int rgi = eventIndexFor(f->graph[W[u]].ctid, f->graph[W[u]].idx - 1);
		int src = rgi >= 0 ? findStamp(f->graph[rgi].rf) : -1;
		if (src >= 0 && G[src] >= 0 && G[src] != (int)u) {
			par[u] = G[src];
			out[G[src]] = 1;	/* not the last of its block */
		}
	}
	for (unsigned int u = 0;u < nw;u++) {
		int b = u;
		for (unsigned int steps = 0;par[b] >= 0 && steps < nw;steps++)
			b = par[b];
		blk[u] = b;
	}
	PVec<uint8_t> blkOut;
	blkOut.resize(nw, 0);
	for (unsigned int i = 0;i < ne;i++) {
		int ga = grp[i];
		if (ga < 0 || blkOut[blk[ga]])
			continue;
		int xi = i < nw ? W[i] : R[i - nw];
		ModelAction *X = execAct[xi];
		int kx = f->graph[xi].kind;
		for (unsigned int j = 0;j < ne;j++) {
			int gb = grp[j];
			if (j == i || gb < 0 || blk[gb] == blk[ga])
				continue;
			int yj = j < nw ? W[j] : R[j - nw];
			if (hbBefore(X, kx, execAct[yj], f->graph[yj].kind)) {
				blkOut[blk[ga]] = 1;
				break;
			}
		}
	}
	for (unsigned int u = 0;u < nw;u++)
		if (blkOut[blk[u]])
			out[u] = 1;
	int best = -1;
	for (unsigned int a = 0;a < W.size();a++) {
		if (out[a]) continue;
		if (best < 0 || eventLess(best, W[a]))
			best = W[a];
	}
	return best;
}

/** TruSt's maximal-extension test (reads-from variant) for a backward
 *  revisit of read rgi by write wgi. */
bool TrustDriver::maximalExtension(int rgi, int wgi, const int *wview)
{
	TFrame *f = top();
	int rstamp = f->graph[rgi].stamp;
	for (unsigned int e = rgi;e < f->graph.size();e++) {
		TEvent &ev = f->graph[e];
		if (execAct[e] == NULL)
			continue;
		bool deleted = (int)e != rgi && !porfContains(wview, e);
		if ((int)e != rgi && !deleted)
			continue;
		if (!ev.revisitable) {
			failMonotone = true;
			failWhy = "deleted event not revisitable";
			return false;
		}
		if (isWriteKind(ev.kind) && ev.kind != TK_NAWRITE) {
			/* must not have backward-revisited a read (NA writes are
			 * materialized lazily and never revisit) */
			if (e < minReader.size() && minReader[e] < (int)e) {
				failMonotone = true;
				failWhy = "deleted write was read by an earlier read";
				return false;
			}
		} else if (isReadKind(ev.kind)) {
			uintptr_t loc = (uintptr_t)execAct[e]->get_location();
			int expect = -1;
			if ((int)e != rgi) {
				/* latest deleted write to loc executed before e.  A
				 * materialized NA write gets its stamp when first read,
				 * after events it precedes, so order by execution time:
				 * an NA store happened right after the action whose
				 * sequence number it carries. */
				uint64_t te = 2 * (uint64_t)execAct[e]->get_seq_number();
				uint64_t best = 0;
				auto consider = [&](int j) {
					TEvent &w = f->graph[j];
					if (j == (int)e || !execAct[j] || !isWriteKind(w.kind) ||
							(uintptr_t)execAct[j]->get_location() != loc ||
							porfContains(wview, j))
						return false;
					uint64_t tj = 2 * (uint64_t)execAct[j]->get_seq_number() +
						(w.kind == TK_NAWRITE ? 1 : 0);
					if (tj < te && (expect < 0 || tj > best)) {
						expect = j;
						best = tj;
					}
					return w.kind != TK_NAWRITE;
				};
				/* before e: stamps of atomic writes follow execution
				 * order, and an NA write executed before its stamp, so
				 * everything below the first atomic write is older */
				for (int j = (int)e - 1;j > rgi;j--)
					if (consider(j))
						break;
				/* after e: only NA writes materialized later */
				for (unsigned int k = 0;k < naGis.size();k++)
					if (naGis[k] > (int)e)
						consider(naGis[k]);
			}
			bool viaKept = expect < 0;
			/* cheap test first: the read's own source is forced
			 * below another kept write (maxKeptWrite is quadratic) */
			if (expect < 0 && !keptWriteNotMax(findStamp(ev.rf), loc, rstamp, wview))
				expect = maxKeptWrite(loc, rstamp, wview);
			if (expect < 0 || f->graph[expect].stamp != ev.rf) {
				/* a deleted read not reading the latest deleted write
				 * fails for every older candidate too */
				failMonotone = !viaKept;
				snprintf(failBuf, sizeof(failBuf), "read #%d reads #%d, maximal is #%d", ev.stamp, ev.rf,
								 expect < 0 ? -1 : f->graph[expect].stamp);
				failWhy = failBuf;
				return false;
			}
		}
	}
	return true;
}

void TrustDriver::calcRevisits(int wgi, ModelAction *w)
{
	TFrame *f = top();
	uintptr_t loc = (uintptr_t)w->get_location();
	int *wview = &porf[wgi * nthreadsCap];
	revWrite = wgi;
	/* candidates, newest first */
	for (int r = wgi - 1;r >= 0;r--) {
		TEvent &ev = f->graph[r];
		if (!isReadKind(ev.kind) || execAct[r] == NULL)
			continue;
		if ((uintptr_t)execAct[r]->get_location() != loc)
			continue;
		if (porfContains(wview, r))
			continue;
		failMonotone = false;
		bool ok = maximalExtension(r, wgi, wview);
		if (model->params.verbose >= 3)
			model_print("TruSt: revisit #%d by #%d: %s\n", ev.stamp, f->graph[wgi].stamp,
									ok ? "yes" : failWhy);
		if (!ok) {
			/* Only failures that do not involve maxKept are monotone in
			 * the candidate (see the review, C1); others may pass for
			 * an older read. */
			if (failMonotone)
				break;
			continue;
		}
		TWork item;
		item.kind = TW_BACKREV;
		item.rstamp = ev.stamp;
		item.wstamp = f->graph[wgi].stamp;
		item.nview = f->nextctid;
		item.view = (int *) model_malloc(sizeof(int) * item.nview);
		for (int i = 0;i < item.nview;i++)
			item.view[i] = i < nthreadsCap ? wview[i] : -1;
		f->work.push_back(item);
	}
}

/* ------------------------------------------------------------------ */
/* Moving between executions                                            */
/* ------------------------------------------------------------------ */

/** The lowest canonical thread id the top graph does not reference.
 *  Ids are recycled: a thread whose creation event was cut away has no
 *  event left in the graph (its events are porf-after the creation), so
 *  nothing refers to its old id.  Pending backward revisits of the frame
 *  only refer to threads created before their write, which every cut that
 *  precedes them keeps.  So the number of ids in use never exceeds the
 *  number of threads of one execution. */
int TrustDriver::allocCtid()
{
	TFrame *f = top();
	PVec<uint8_t> &used = scratchUsed;
	used.clear();
	used.resize(f->nextctid + 1, 0);
	for (unsigned int i = 0;i < f->graph.size();i++) {
		const TEvent &ev = f->graph[i];
		if (ev.ctid >= 0 && ev.ctid < f->nextctid)
			used[ev.ctid] = 1;
		if (ev.child != TRUST_NONE && ev.child < f->nextctid)
			used[ev.child] = 1;
	}
	int c = 2;	/* 0: init/model thread, 1: main */
	while (c < f->nextctid && used[c])
		c++;
	return c;
}

/** Shrink nextctid to just past the largest id the graph references. */
static int ctidBound(const PVec<TEvent> &g)
{
	int n = 2;
	for (unsigned int i = 0;i < g.size();i++) {
		if (g[i].ctid + 1 > n)
			n = g[i].ctid + 1;
		if (g[i].child != TRUST_NONE && g[i].child + 1 > n)
			n = g[i].child + 1;
	}
	return n;
}

void TrustDriver::cutTo(int stamp)
{
	TFrame *f = top();
	unsigned int n = 0;
	while (n < f->graph.size() && f->graph[n].stamp <= stamp)
		n++;
	f->graph.truncate(n);
	f->nextctid = ctidBound(f->graph);
}

void TrustDriver::applyReadAlt(TWork &w)
{
	cutTo(w.rstamp);
	int rgi = findStamp(w.rstamp);
	ASSERT(rgi >= 0);
	top()->graph[rgi].rf = w.wstamp;
}

void TrustDriver::applyBackRev(TWork &w)
{
	TFrame *f = top();
	cutTo(w.wstamp);
	TFrame *nf = new TFrame();
	nf->nextstamp = f->nextstamp;
	nf->nextctid = f->nextctid;
	nf->revStamp = w.rstamp;
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent ev = f->graph[i];
		bool inview;
		if (ev.kind == TK_NAWRITE)
			inview = ev.ctid == TRUST_INIT_CTID ||
							 (ev.ctid < w.nview && w.view[ev.ctid] >= ev.idx);
		else
			inview = ev.ctid < w.nview && w.view[ev.ctid] >= ev.idx;
		if (ev.stamp > w.rstamp && !inview)
			continue;
		if (inview)
			ev.revisitable = 0;
		if (ev.stamp == w.rstamp)
			ev.rf = w.wstamp;
		nf->graph.push_back(ev);
	}
	nf->nextctid = ctidBound(nf->graph);
	stack.push_back(nf);
}

bool TrustDriver::popWork()
{
	while (true) {
		TFrame *f = top();
		if (f->work.empty()) {
			if (stack.size() == 1)
				return false;
			stack.pop_back();
			delete f;
			continue;
		}
		TWork w = f->work.back();
		f->work.pop_back();
		if (w.kind == TW_READALT)
			applyReadAlt(w);
		else
			applyBackRev(w);
		if (w.view)
			model_free(w.view);
		return true;
	}
}

bool TrustDriver::endExecution(TExecStatus status)
{
	uint64_t t = nowNs();
	nsInExec += t - tExecStart;
	nsTotal += t - tLastEnd;
	tLastEnd = t;
	if (pruned)
		status = TEXEC_PRUNED;
	else if (bounded || cutoff) {
		status = TEXEC_BLOCKED;
		numBounded++;
	}
	if (status == TEXEC_COMPLETE && replayLeft > 0) {
		const TFrame *f = top();
		for (unsigned int i = 0;i < f->graph.size();i++)
			if (execAct[i] == NULL && f->graph[i].kind != TK_NAWRITE) {
				noteLost("recorded event never executed", i);
				break;
			}
	}
	switch (status) {
	case TEXEC_COMPLETE: numComplete++; break;
	case TEXEC_BLOCKED: numBlocked++; break;
	case TEXEC_PRUNED: numPruned++; break;
	case TEXEC_BUGGY: numBuggy++; break;
	}
	if (status == TEXEC_COMPLETE && !noteGraph(graphHash())) {
		numDuplicate++;
		if (model->params.verbose >= 1) {
			model_print("TruSt: duplicate execution (optimality bug)\n");
			printGraph();
		}
	}
	if ((status == TEXEC_COMPLETE || status == TEXEC_BUGGY) && model->params.verbose >= 2)
		printGraph();
	if (status == TEXEC_BUGGY && !model->params.trustall)
		return false;
	return popWork();
}

void TrustDriver::printStats() const
{
	model_print("TruSt: complete executions: %d\n", numComplete);
	model_print("TruSt: blocked executions: %d\n", numBlocked);
	model_print("TruSt: pruned (inconsistent) executions: %d\n", numPruned);
	model_print("TruSt: buggy executions: %d\n", numBuggy);
	if (numBounded)
		model_print("TruSt: executions cut off by the event bound: %d (INCOMPLETE)\n", numBounded);
	if (numDuplicate)
		model_print("TruSt: DUPLICATE executions: %d\n", numDuplicate);
	if (numScGiveUp)
		model_print("TruSt: SC consistency searches that gave up: %d (INCOMPLETE; see -S)\n", numScGiveUp);
	if (numLost)
		model_print("TruSt: REPLAYS THAT LOST A RECORDED EVENT: %d (tool bug; exploration incomplete)\n", numLost);
	if (model->params.verbose >= 1)
		model_print("TruSt: time in executions %.3fs of %.3fs\n", nsInExec / 1e9, nsTotal / 1e9);
}

void TrustDriver::printGraph() const
{
	const TFrame *f = stack[stack.size() - 1];
	model_print("TruSt graph (%u events):\n", f->graph.size());
	for (unsigned int i = 0;i < f->graph.size();i++) {
		const TEvent &ev = f->graph[i];
		if (ev.kind == TK_OTHER)
			continue;
		model_print("  #%d T%d.%d %s loc=%p", ev.stamp, ev.ctid, ev.idx, kindStr(ev.kind), (void *)ev.loc);
		if (isReadKind(ev.kind))
			model_print(" rf=#%d", ev.rf);
		if (isWriteKind(ev.kind))
			model_print(" val=%" PRIu64, ev.value);
		model_print("%s\n", ev.revisitable ? "" : " [nr]");
	}
}
