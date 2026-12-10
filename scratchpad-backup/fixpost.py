import sys
p=sys.argv[1]+'/trust.cc'; s=open(p).read()
a='''			if (ev.kind == TK_RMWR && replayLeft > 1 && ev.stamp == f->revStamp &&
					eventIndexFor(ctid, ev.idx + 1) < 0)
				continue;'''
b='''			if (ev.kind == TK_RMWR && replayLeft > 1 && ev.stamp == f->revStamp &&
					eventIndexFor(ctid, ev.idx + 1) < 0 && willWrite(t->get_pending(), ev))
				continue;'''
assert s.count(a)==1; s=s.replace(a,b)
a='''Thread * TrustDriver::selectThread()'''
b='''/** Will the RMW read pend, reading as recorded in ev, also write?  A CAS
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

Thread * TrustDriver::selectThread()'''
assert s.count(a)==1; s=s.replace(a,b)
open(p,'w').write(s)
p=sys.argv[1]+'/trust.h'; s=open(p).read()
a='''	bool eventLess(int g1, int g2) const;'''
b='''	bool eventLess(int g1, int g2) const;
	bool willWrite(ModelAction *pend, const TEvent &ev) const;'''
assert s.count(a)==1; s=s.replace(a,b)
open(p,'w').write(s)
