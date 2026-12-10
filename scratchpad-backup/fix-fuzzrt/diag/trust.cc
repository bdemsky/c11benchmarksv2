/** @file trust.cc
 *  @brief TruSt-style exhaustive exploration (GenMC mode).
 *
 *  See doc/genmc-mode.md.  Terminology:
 *    gi     index of an event in the top frame's graph (sorted by stamp)
 *    stamp  insertion order of an event; stable across executions
 *    ctid   canonical thread id (stable across executions)
 */

#include <stdio.h>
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
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000000000ULL + ts.tv_nsec;
}

TrustDriver *trust = NULL;
static const char *failWhy = "";
static char failBuf[128];
static bool failMonotone;

#define PORF_STRIDE 64		/* maximum number of canonical threads */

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
	numComplete(0), numBlocked(0), numPruned(0), numBuggy(0), numDuplicate(0), numBounded(0),
	nsInExec(0), nsTotal(0), tExecStart(0), tLastEnd(0),
	exec(NULL), nthreadsCap(PORF_STRIDE), replayLeft(0), curGi(-1),
	pruned(false), atomicityViolation(false)
{
	sc = new SCCheck();
	seenHashes = NULL;
	seenCap = seenCount = 0;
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
	annot.clear();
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
	int pa[PORF_STRIDE], pb[PORF_STRIDE];
	int na = 0, nb = 0;
	for (int c = a;c > 1 && c < (int)parentC.size() && na < PORF_STRIDE;c = parentC[c])
		pa[na++] = createIdx[c];
	for (int c = b;c > 1 && c < (int)parentC.size() && nb < PORF_STRIDE;c = parentC[c])
		pb[nb++] = createIdx[c];
	/* paths were collected leaf first */
	int i = na - 1, j = nb - 1;
	while (i >= 0 && j >= 0) {
		if (pa[i] != pb[j])
			return pa[i] < pb[j] ? -1 : 1;
		i--; j--;
	}
	if (i < 0 && j < 0)
		return a < b ? -1 : 1;	/* unreachable for distinct threads */
	return i < 0 ? -1 : 1;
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
	uint64_t h = mix(threadHash(ev.ctid) ^ ((uint64_t)(ev.idx + 2) << 8) ^ ev.kind);
	if (ev.kind == TK_NAWRITE)
		h = mix(h ^ ev.loc);
	return h;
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
	thrOff.clear();
	thrOff.resize(f->nextctid + 1, 0);
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (ev.kind != TK_NAWRITE)
			thrOff[ev.ctid + 1]++;
	}
	for (int c = 0;c < f->nextctid;c++)
		thrOff[c + 1] += thrOff[c];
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
	thrEv.clear();
	thrEv.resize(thrOff[f->nextctid], -1);
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (ev.kind == TK_NAWRITE)
			continue;
		int pos = thrOff[ev.ctid] + ev.idx;
		ASSERT(pos < thrOff[ev.ctid + 1]);
		thrEv[pos] = i;
	}
}

int TrustDriver::eventIndexFor(int ctid, int idx) const
{
	if (ctid + 1 >= (int)thrOff.size())
		return -1;
	int pos = thrOff[ctid] + idx;
	if (pos >= thrOff[ctid + 1])
		return -1;
	return thrEv[pos];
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
		/* a thread in the sleep set is blocked (timed wait, sleep) */
		if (t->is_complete() || !t->get_pending() || !sched->is_enabled(tid) || sched->is_sleep_set(tid))
			continue;
		if (!exec->check_action_enabled(t->get_pending()))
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
	if (best == NULL) {
		/* Nothing else can run: time out the lowest-numbered thread in a
		 * timed wait or sleep.  Deterministic, so replays agree; a
		 * timeout is explored only where it is the sole way forward. */
		for (unsigned int i = MAIN_THREAD_ID;i < exec->get_num_threads();i++) {
			thread_id_t tid = int_to_id(i);
			Thread *t = exec->get_thread(tid);
			if (t->is_complete() || !t->get_pending() || !sched->is_sleep_set(tid))
				continue;
			sched->remove_sleep(t);
			t->set_wakeup_state(true);
			exec->remove_condvar_waiter(t);
			return t;
		}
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
	int gi = eventIndexFor(ctid, idx);
	curNew = (gi < 0);
	if (gi >= 0) {
		TEvent &ev = f->graph[gi];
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
		ev.loc = (uintptr_t)act->get_location();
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
	/* Rebuilding is simplest and new events are added only in the
	 * extension phase; amortized cost is fine for now. */
	(void)ctid; (void)idx; (void)gi;
	buildThreadIndex();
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
	computePorf(gi, act);
	if (ev.kind == TK_WRITE || ev.kind == TK_RMWW) {
		if ((unsigned)ev.ctid >= iterWrote.size())
			iterWrote.resize(ev.ctid + 1, 3);
		/* GenMC: an exchange that writes the value it read has no
		 * effect (we extend this to every fetch-and-op) */
		bool fai = isFaiEvent(gi);
		ModelAction *rf = act->get_reads_from();
		if (!(fai && rf && rf->get_write_value() == act->get_write_value()))
			iterWrote[ev.ctid] |= fai ? 1 : 3;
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
	if (ev.ctid >= nthreadsCap) {
		model_print("TruSt: too many threads (max %d)\n", nthreadsCap);
		exit(EXIT_FAILURE);
	}
	if (v[ev.ctid] < ev.idx)
		v[ev.ctid] = ev.idx;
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
		ctid = f->nextctid++;
		ev.child = ctid;
		c2rt.resize(f->nextctid, -1);
		nextIdx.resize(f->nextctid, 0);
		createGi.resize(f->nextctid, -1);
		buildThreadIndex();
	}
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
	/* Recorded already? */
	int gi = -1;
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (ev.kind == TK_NAWRITE && ev.ctid == ctid && ev.idx == k && ev.loc == loc && execAct[i] == NULL) {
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
		ev.rf = TRUST_NONE;
		ev.child = TRUST_NONE;
		ev.value = w->get_value();
		f->graph.push_back(ev);
		gi = f->graph.size() - 1;
		execAct.push_back(NULL);
		porf.resize(f->graph.size() * nthreadsCap, -1);
	}
	execAct[gi] = w;
	naActs.push_back(w);
	naGis.push_back(gi);
	computePorf(gi, w);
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
		prune("recorded reads-from is not consistent");
		return NULL;
	}
	TAnnot an = { 0, 0, 0 };
	if ((unsigned)ev.ctid < annot.size()) {
		an = annot[ev.ctid];
		annot[ev.ctid].pred = 0;
	}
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
		TAnnot none = { 0, 0, 0 };
		annot.resize(ct + 1, none);
	}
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

bool TrustDriver::zneMayPass(ModelAction *act)
{
	TFrame *f = top();
	int c = ctidOf(act->get_tid());
	if (c < 0)
		return true;
	if (eventIndexFor(c, nextIdx[c]) >= 0)
		return true;	/* replay: the recorded execution passed */
	if ((unsigned)c < iterWrote.size() && (iterWrote[c] & 2))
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
	return sc->consistent();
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
int TrustDriver::maxKeptWrite(uintptr_t loc, int rstamp, const int *wview)
{
	TFrame *f = top();
	PVec<int> &W = scratchW, &R = scratchR, &out = scratchOut;
	W.clear();
	R.clear();
	for (unsigned int i = 0;i < f->graph.size();i++) {
		TEvent &ev = f->graph[i];
		if (execAct[i] == NULL || (uintptr_t)execAct[i]->get_location() != loc)
			continue;
		if ((int)i == revWrite || f->graph[i].stamp == rstamp || !inKept(i, rstamp, wview))
			continue;
		if (isWriteKind(ev.kind))
			W.push_back(i);
		else if (isReadKind(ev.kind))
			R.push_back(i);
	}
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
	out.clear();
	out.resize(W.size(), 0);	/* 1 if the write has a successor */
	for (unsigned int a = 0;a < W.size();a++) {
		int wa = W[a];
		ModelAction *A = execAct[wa];
		int ka = f->graph[wa].kind;
		for (unsigned int b = 0;b < W.size() && !out[a];b++) {
			if (a == b) continue;
			int wb = W[b];
			ModelAction *B = execAct[wb];
			int kb = f->graph[wb].kind;
			int sb = f->graph[wb].stamp, sa = f->graph[wa].stamp;
			/* CoWW */
			if (hbBefore(A, ka, B, kb)) { out[a] = 1; break; }
			for (unsigned int j = 0;j < R.size();j++) {
				TEvent &re = f->graph[R[j]];
				ModelAction *RA = execAct[R[j]];
				/* CoWR: A hb r, r reads B */
				if (re.rf == sb && hbBefore(A, ka, RA, re.kind)) { out[a] = 1; break; }
				/* CoRW: r reads A, r hb B */
				if (re.rf == sa && hbBefore(RA, re.kind, B, kb)) { out[a] = 1; break; }
				/* RMW: B reads A (B's read part is R[j] and the same action) */
				if (re.rf == sa && kb == TK_RMWW && RA == B) { out[a] = 1; break; }
			}
			if (out[a]) break;
			/* CoRR: r1 reads A, r2 reads B, r1 hb r2 */
			for (unsigned int j = 0;j < R.size() && !out[a];j++) {
				TEvent &r1 = f->graph[R[j]];
				if (r1.rf != sa) continue;
				for (unsigned int k = 0;k < R.size();k++) {
					TEvent &r2 = f->graph[R[k]];
					if (r2.rf != sb) continue;
					if (hbBefore(execAct[R[j]], r1.kind, execAct[R[k]], r2.kind)) { out[a] = 1; break; }
				}
			}
		}
	}
	/* RMW atomicity: an RMW u reading w is co-after w and before every
	 * other successor of w; so if w has a successor other than u, u has
	 * one too.  Iterate to a fixpoint along RMW chains. */
	bool changed = true;
	while (changed) {
		changed = false;
		for (unsigned int u = 0;u < W.size();u++) {
			if (out[u] || f->graph[W[u]].kind != TK_RMWW)
				continue;
			/* the read part is the previous event of the same thread */
			int rgi = eventIndexFor(f->graph[W[u]].ctid, f->graph[W[u]].idx - 1);
			if (rgi < 0) continue;
			int src = f->graph[rgi].rf;
			for (unsigned int a = 0;a < W.size();a++) {
				if (f->graph[W[a]].stamp != src) continue;
				/* does src have a successor other than u?  It has u
				 * itself as successor, so check the other edges by
				 * recomputing without u. */
				for (unsigned int b = 0;b < W.size();b++) {
					if (b == a || b == u) continue;
					int wb = W[b];
					int sb = f->graph[wb].stamp;
					ModelAction *A = execAct[W[a]], *B = execAct[wb];
					int ka = f->graph[W[a]].kind, kb = f->graph[wb].kind;
					bool edge = hbBefore(A, ka, B, kb);
					for (unsigned int j = 0;j < R.size() && !edge;j++) {
						TEvent &re = f->graph[R[j]];
						ModelAction *RA = execAct[R[j]];
						if (re.rf == sb && hbBefore(A, ka, RA, re.kind)) edge = true;
						else if (re.rf == src && hbBefore(RA, re.kind, B, kb)) edge = true;
					}
					if (edge) { out[u] = 1; changed = true; break; }
				}
			}
		}
	}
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
			for (unsigned int j = 0;j < e;j++) {
				TEvent &r = f->graph[j];
				if (isReadKind(r.kind) && r.rf == ev.stamp && execAct[j] != NULL) {
					failMonotone = true;
					failWhy = "deleted write was read by an earlier read";
					return false;
				}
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
			if (expect < 0)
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

void TrustDriver::cutTo(int stamp)
{
	TFrame *f = top();
	unsigned int n = 0;
	while (n < f->graph.size() && f->graph[n].stamp <= stamp)
		n++;
	f->graph.truncate(n);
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
