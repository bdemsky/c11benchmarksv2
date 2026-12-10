/** @file sccheck.cc
 *  @brief Exact RC11 consistency check for a reads-from graph (lazy SC).
 *
 *  RC11 (Lahav et al., PLDI'17), with C++20 release sequences as computed
 *  by C11Tester's clock vectors:
 *    scb      = po | po|<>loc ; hb ; po|<>loc | hb|loc | co | fr
 *    psc_base = ([E_sc] | [F_sc];hb?) ; scb ; ([E_sc] | hb?;[F_sc])
 *    psc_F    = [F_sc] ; (hb | hb;eco;hb) ; [F_sc]
 *  and the graph is consistent iff coherence and atomicity hold and
 *  psc_base | psc_F is acyclic.  co is found by search: forced edges
 *  (coherence with hb, RMW atomicity) are closed, then unordered pairs are
 *  oriented one at a time, pruning as soon as psc has a cycle (adding co
 *  edges only adds psc edges).
 */

#include <string.h>
#include "sccheck.h"
#include "action.h"
#include "clockvector.h"
#include "common.h"
#include "model.h"
#include "threads-model.h"

SCCheck::SCCheck() :
	nodes(NULL), n(0), cap(0), words(0), nsc(0),
	hb(NULL), hbq(NULL), scbStatic(NULL), result(NULL), steps(0), limit(0), gave_up(false)
{
}

SCCheck::~SCCheck()
{
	reset();
	if (nodes)
		model_free(nodes);
}

void SCCheck::reset()
{
	if (hb) model_free(hb);
	if (hbq) model_free(hbq);
	if (scbStatic) model_free(scbStatic);
	if (result) model_free(result);
	hb = hbq = scbStatic = result = NULL;
	n = 0;
	gave_up = false;
	nsc = 0;
}

uint64_t * SCCheck::newMatrix() const
{
	size_t sz = sizeof(uint64_t) * (size_t)n * words;
	uint64_t *m = (uint64_t *) model_malloc(sz ? sz : 8);
	memset(m, 0, sz);
	return m;
}

int SCCheck::addEvent(ModelAction *act, ClockVector *naPredCv, bool readOnly)
{
	if (n == cap) {
		cap = cap ? cap * 2 : 64;
		nodes = (Node *) model_realloc(nodes, sizeof(Node) * cap);
	}
	Node &nd = nodes[n];
	memset(&nd, 0, sizeof(nd));
	nd.act = act;
	nd.isF = act->is_fence();
	nd.isR = !nd.isF && act->is_read();
	nd.isW = !nd.isF && !readOnly && act->is_write();
	nd.isNA = act->get_type() == NONATOMIC_WRITE;
	nd.isSC = !nd.isNA && act->is_seqcst();
	nd.loc = nd.isF ? NULL : act->get_location();
	nd.tid = id_to_int(act->get_tid());
	nd.seq = act->get_seq_number();
	nd.rf = -1;
	nd.rfAct = nd.isR ? act->get_reads_from() : NULL;
	nd.naPredCv = naPredCv;
	if (nd.isSC)
		nsc++;
	return n++;
}

int SCCheck::addPending(ModelAction *act, ClockVector *cv, ClockVector *acqcv, ModelAction *rf)
{
	int i = addEvent(act);
	Node &nd = nodes[i];
	nd.isR = true;
	nd.isW = false;		/* the write part of an RMW comes later */
	nd.pending = true;
	nd.cv = cv;
	nd.acqcv = acqcv;
	nd.rfAct = rf;
	return i;
}

/** Does clock vector cv include node i? */
static bool cvSees(ClockVector *cv, const ModelAction *a, bool isNA)
{
	if (cv == NULL)
		return false;
	if (isNA) {
		if (a->get_seq_number() == 0)
			return true;	/* initial value */
		/* the store happened after the thread's action with this
		 * sequence number: cv must see a later action of the thread */
		return cv->getClock(a->get_tid()) > a->get_seq_number();
	}
	return cv->synchronized_since(a);
}

bool SCCheck::hbAct(int i, int j) const
{
	if (i == j)
		return false;
	const Node &a = nodes[i], &b = nodes[j];
	if (a.pending)
		return false;	/* po-maximal, nothing after it */
	if (b.isNA && a.isNA && b.seq == 0)
		return false;
	if (b.isNA) {
		if (b.seq == 0)
			return false;	/* nothing is before an initial value */
		if (a.isNA)
			return a.seq == 0 || (a.tid == b.tid && a.seq < b.seq) ||
						 cvSees(b.naPredCv, a.act, true);
		if (a.tid == b.tid)
			return a.seq <= b.seq;
		return cvSees(b.naPredCv, a.act, false);
	}
	if (b.pending)
		return cvSees(b.cv, a.act, a.isNA) || cvSees(b.acqcv, a.act, a.isNA);
	return cvSees(b.act->get_cv(), a.act, a.isNA);
}

bool SCCheck::poAct(int i, int j) const
{
	if (i == j)
		return false;
	const Node &a = nodes[i], &b = nodes[j];
	if (a.tid != b.tid || (a.isNA && a.seq == 0) || (b.isNA && b.seq == 0))
		return false;
	if (a.seq != b.seq)
		return a.seq < b.seq;
	return !a.isNA && b.isNA;
}

static bool diffLoc(const void *a, const void *b, bool af, bool bf)
{
	return af || bf || a != b;
}

void SCCheck::buildStatic()
{
	words = (n + 63) / 64;
	hb = newMatrix();
	hbq = newMatrix();
	scbStatic = newMatrix();
	for (int i = 0;i < n;i++) {
		set(row(hbq, i), i);
		for (int j = 0;j < n;j++)
			if (hbAct(i, j)) {
				set(row(hb, i), j);
				set(row(hbq, i), j);
			}
	}
	/* P[j] = { d | d po j, loc(d) != loc(j) } */
	uint64_t *P = newMatrix();
	for (int j = 0;j < n;j++)
		for (int d = 0;d < n;d++)
			if (poAct(d, j) && diffLoc(nodes[d].loc, nodes[j].loc, nodes[d].isF, nodes[j].isF))
				set(row(P, j), d);
	uint64_t *U = (uint64_t *) model_malloc(sizeof(uint64_t) * (words ? words : 1));
	for (int i = 0;i < n;i++) {
		uint64_t *s = row(scbStatic, i);
		memset(U, 0, sizeof(uint64_t) * words);
		for (int c = 0;c < n;c++)
			if (poAct(i, c) && diffLoc(nodes[i].loc, nodes[c].loc, nodes[i].isF, nodes[c].isF)) {
				const uint64_t *h = row(hb, c);
				for (int w = 0;w < words;w++)
					U[w] |= h[w];
			}
		for (int j = 0;j < n;j++) {
			if (i == j)
				continue;
			bool e = poAct(i, j);
			if (!e && get(row(hb, i), j) && !nodes[i].isF && !nodes[j].isF &&
					nodes[i].loc == nodes[j].loc)
				e = true;
			if (!e) {
				const uint64_t *p = row(P, j);
				for (int w = 0;w < words;w++)
					if (U[w] & p[w]) {
						e = true;
						break;
					}
			}
			if (e)
				set(s, j);
		}
	}
	model_free(U);
	model_free(P);
}

/** Transitive closure of co with RMW atomicity.  Returns false if co has
 *  a cycle. */
bool SCCheck::closeCo(uint64_t *co) const
{
	bool changed = true;
	while (changed) {
		changed = false;
		/* Warshall */
		for (int k = 0;k < n;k++) {
			if (!nodes[k].isW)
				continue;
			const uint64_t *rk = row(co, k);
			for (int i = 0;i < n;i++) {
				uint64_t *ri = row(co, i);
				if (!get(ri, k))
					continue;
				for (int w = 0;w < words;w++) {
					uint64_t nv = ri[w] | rk[w];
					if (nv != ri[w]) {
						ri[w] = nv;
						changed = true;
					}
				}
			}
		}
		/* an RMW u reading w comes immediately after w */
		for (int u = 0;u < n;u++) {
			const Node &U = nodes[u];
			if (!U.isR || !U.isW || U.rf < 0)
				continue;
			int w = U.rf;
			for (int x = 0;x < n;x++) {
				if (x == u || x == w || !nodes[x].isW || nodes[x].loc != U.loc)
					continue;
				if (get(row(co, w), x) && !get(row(co, u), x)) {
					set(row(co, u), x);
					changed = true;
				}
				if (get(row(co, x), u) && !get(row(co, x), w)) {
					set(row(co, x), w);
					changed = true;
				}
			}
		}
	}
	for (int i = 0;i < n;i++)
		if (get(row(co, i), i))
			return false;
	return true;
}

bool SCCheck::pscAcyclic(const uint64_t *co) const
{
	if (nsc == 0)
		return true;
	/* scb and eco over all nodes */
	uint64_t *scb = newMatrix();
	uint64_t *eco = newMatrix();
	memcpy(scb, scbStatic, sizeof(uint64_t) * (size_t)n * words);
	bool anyF = false;
	for (int i = 0;i < n;i++)
		if (nodes[i].isF && nodes[i].isSC)
			anyF = true;
	for (int i = 0;i < n;i++) {
		uint64_t *s = row(scb, i);
		const uint64_t *c = row(co, i);
		for (int w = 0;w < words;w++)
			s[w] |= c[w];
		/* fr: i reads w0, w0 co x */
		if (nodes[i].isR && nodes[i].rf >= 0) {
			const uint64_t *c0 = row(co, nodes[i].rf);
			for (int x = 0;x < n;x++)
				if (x != i && get(c0, x))
					set(s, x);
		}
	}
	if (anyF) {
		for (int i = 0;i < n;i++) {
			uint64_t *e = row(eco, i);
			/* co and fr (already in scb, but scb has more) */
			const uint64_t *c = row(co, i);
			for (int w = 0;w < words;w++)
				e[w] |= c[w];
			if (nodes[i].isR && nodes[i].rf >= 0) {
				const uint64_t *c0 = row(co, nodes[i].rf);
				for (int x = 0;x < n;x++)
					if (x != i && get(c0, x))
						set(e, x);
			}
		}
		/* add rf, co;rf and fr;rf */
		for (int y = 0;y < n;y++) {
			if (!nodes[y].isR || nodes[y].rf < 0)
				continue;
			int z = nodes[y].rf;
			set(row(eco, z), y);
			for (int x = 0;x < n;x++)
				if (x != y && get(row(eco, x), z))
					set(row(eco, x), y);
		}
	}
	/* psc over SC nodes */
	int *sc = (int *) model_malloc(sizeof(int) * n);
	int m = 0;
	for (int i = 0;i < n;i++)
		if (nodes[i].isSC)
			sc[m++] = i;
	uint8_t *adj = (uint8_t *) model_malloc(m > 0 ? m * m : 1);
	memset(adj, 0, m * m);
	uint64_t *R = (uint64_t *) model_malloc(sizeof(uint64_t) * (words ? words : 1));
	uint64_t *RF = (uint64_t *) model_malloc(sizeof(uint64_t) * (words ? words : 1));
	for (int ai = 0;ai < m;ai++) {
		int a = sc[ai];
		/* R = scb-successors of X(a) */
		memset(R, 0, sizeof(uint64_t) * words);
		memset(RF, 0, sizeof(uint64_t) * words);
		const uint64_t *sa = row(scb, a);
		for (int w = 0;w < words;w++)
			R[w] |= sa[w];
		if (nodes[a].isF) {
			for (int x = 0;x < n;x++)
				if (get(row(hb, a), x)) {
					const uint64_t *sx = row(scb, x);
					const uint64_t *ex = row(eco, x);
					for (int w = 0;w < words;w++) {
						R[w] |= sx[w];
						RF[w] |= ex[w];
					}
				}
		}
		for (int bi = 0;bi < m;bi++) {
			int b = sc[bi];
			bool e = get(R, b);
			if (!e && nodes[b].isF) {
				for (int y = 0;y < n && !e;y++)
					if (get(row(hb, y), b) && (get(R, y) || (nodes[a].isF && get(RF, y))))
						e = true;
				if (!e && nodes[a].isF && get(row(hb, a), b))
					e = true;
			}
			if (e)
				adj[ai * m + bi] = 1;
		}
	}
	model_free(R);
	model_free(RF);
	/* cycle detection: iterative DFS */
	uint8_t *color = (uint8_t *) model_malloc(m ? m : 1);
	int *stk = (int *) model_malloc(sizeof(int) * (2 * m + 2));
	memset(color, 0, m);
	bool acyclic = true;
	for (int s = 0;s < m && acyclic;s++) {
		if (color[s])
			continue;
		int sp = 0;
		stk[sp++] = s;
		stk[sp++] = 0;
		color[s] = 1;
		while (sp > 0 && acyclic) {
			int v = stk[sp - 2];
			int &next = stk[sp - 1];
			if (next >= m) {
				color[v] = 2;
				sp -= 2;
				continue;
			}
			int u = next++;
			if (!adj[v * m + u])
				continue;
			if (color[u] == 1) {
				acyclic = false;
			} else if (color[u] == 0) {
				color[u] = 1;
				stk[sp++] = u;
				stk[sp++] = 0;
			}
		}
	}
	model_free(color);
	model_free(stk);
	model_free(adj);
	model_free(sc);
	model_free(scb);
	model_free(eco);
	return acyclic;
}

bool SCCheck::search(uint64_t *co, int depth)
{
	if (gave_up)
		return false;
	if (++steps > limit && limit > 0) {
		gave_up = true;	/* reported by the caller */
		return false;
	}
	if (!closeCo(co) || !pscAcyclic(co))
		return false;
	/* first unordered pair of writes to the same location */
	for (int i = 0;i < n;i++) {
		if (!nodes[i].isW)
			continue;
		for (int j = i + 1;j < n;j++) {
			if (!nodes[j].isW || nodes[j].loc != nodes[i].loc)
				continue;
			if (get(row(co, i), j) || get(row(co, j), i))
				continue;
			size_t sz = sizeof(uint64_t) * (size_t)n * words;
			uint64_t *c = (uint64_t *) model_malloc(sz);
			memcpy(c, co, sz);
			set(row(c, i), j);
			bool ok = search(c, depth + 1);
			if (!ok) {
				memcpy(c, co, sz);
				set(row(c, j), i);
				ok = search(c, depth + 1);
			}
			model_free(c);
			return ok;
		}
	}
	if (!result)
		result = newMatrix();
	memcpy(result, co, sizeof(uint64_t) * (size_t)n * words);
	return true;
}

bool SCCheck::consistent()
{
	/* resolve reads-from to node indices */
	for (int i = 0;i < n;i++) {
		if (!nodes[i].isR || nodes[i].rfAct == NULL)
			continue;
		for (int j = 0;j < n;j++)
			if (j != i && nodes[j].isW && nodes[j].act == nodes[i].rfAct) {
				nodes[i].rf = j;
				break;
			}
	}
	buildStatic();
	uint64_t *co = newMatrix();
	for (int a = 0;a < n;a++) {
		if (!nodes[a].isW)
			continue;
		for (int b = 0;b < n;b++)
			if (b != a && nodes[b].isW && nodes[b].loc == nodes[a].loc && get(row(hb, a), b))
				set(row(co, a), b);
	}
	for (int r = 0;r < n;r++) {
		const Node &R = nodes[r];
		if (!R.isR || R.rf < 0)
			continue;
		int w = R.rf;
		if (R.isW)
			set(row(co, w), r);	/* RMW */
		for (int x = 0;x < n;x++) {
			if (x == w || x == r || !nodes[x].isW || nodes[x].loc != R.loc)
				continue;
			if (get(row(hb, x), r))
				set(row(co, x), w);	/* CoWR */
			if (get(row(hb, r), x))
				set(row(co, w), x);	/* CoRW */
		}
		for (int r2 = 0;r2 < n;r2++) {
			const Node &R2 = nodes[r2];
			if (r2 == r || !R2.isR || R2.rf < 0 || R2.rf == w || R2.loc != R.loc)
				continue;
			if (get(row(hb, r), r2))
				set(row(co, w), R2.rf);	/* CoRR */
		}
	}
	/* two RMWs reading the same write */
	for (int u = 0;u < n;u++)
		for (int v = u + 1;v < n;v++)
			if (nodes[u].isR && nodes[u].isW && nodes[v].isR && nodes[v].isW &&
					nodes[u].rf >= 0 && nodes[u].rf == nodes[v].rf) {
				model_free(co);
				return false;
			}
	/* reading from oneself or a hb-later write */
	for (int r = 0;r < n;r++)
		if (nodes[r].isR && nodes[r].rf >= 0 && get(row(hb, r), nodes[r].rf)) {
			model_free(co);
			return false;
		}
	steps = 0;
	limit = model->params.trustsclimit;
	bool ok = search(co, 0);
	if (gave_up) {
		ok = false;
		if (result) {
			model_free(result);
			result = NULL;
		}
	}
	model_free(co);
	return ok;
}

ModelAction * SCCheck::coMax(void *loc) const
{
	if (!result)
		return NULL;
	for (int i = 0;i < n;i++) {
		if (!nodes[i].isW || nodes[i].loc != loc)
			continue;
		bool last = true;
		for (int j = 0;j < n && last;j++)
			if (j != i && nodes[j].isW && nodes[j].loc == loc && get(row(result, i), j))
				last = false;
		if (last)
			return nodes[i].act;
	}
	return NULL;
}
