#!/usr/bin/env python3
"""Model of mode-switch-design-v3 (rev 3.1) sections 2 and 3.3: TruSt over
mutex and condition-variable *chains*, with probes, ghosts and TW_PICK.
Also a brute-force enumerator of the consistent graphs of the same encoding.
Not C11Tester code: a paper model for the design review."""
import sys
from collections import defaultdict

INIT = -1

class Ev:
    __slots__ = ('tid','idx','stamp','kind','loc','rf','val','aux','forced','rev','rmw','ghost','what')
    def __init__(s, tid, idx, stamp, kind, loc):
        s.tid=tid; s.idx=idx; s.stamp=stamp; s.kind=kind; s.loc=loc
        s.rf=None; s.val=None; s.aux=None; s.forced=False; s.rev=True; s.rmw=False; s.ghost=False; s.what=''
    def copy(s):
        e = Ev(s.tid,s.idx,s.stamp,s.kind,s.loc)
        e.rf=s.rf; e.val=s.val; e.aux=s.aux; e.forced=s.forced; e.rev=s.rev; e.rmw=s.rmw; e.ghost=s.ghost; e.what=s.what
        return e

class Frame:
    def __init__(s):
        s.graph=[]; s.work=[]; s.nextstamp=0

class Prune(Exception): pass

CV0 = ((), frozenset())   # (waiting in join order, signalled)

class Opts:
    eager = True        # resolve scheduled eagerly (probe) as in 3.3
    park = False        # drop revisits of a probe whose new value still blocks
    picks_first = True  # push TW_PICK before the write's backward revisits
    ghost_picks = True  # a ghost notify pushes picks too
    spur_budget = 0     # >0: a spurious wakeup is a recorded choice (TW_SPUR), at most this many per execution
    ticket = False      # alternative: signalled is a per-wait location, not chain state
    nostale = False     # a resolve's stale candidates in which an untimed waiter still waits are dropped
    spurious = False    # untimed waits may leave spuriously (once per wait)
    verbose = 0

class Exec:
    """One execution: replays frame.graph, then extends it."""
    def __init__(s, drv, prog, frame, forced_pick=None, chooser=None):
        s.drv=drv; s.frame=frame; s.g=frame.graph if frame else []
        s.chooser=chooser
        s.nth=len(prog)
        s.shared={}
        s.gens=[p(s.shared) for p in prog]
        s.pend=[None]*s.nth; s.phase=[0]*s.nth
        s.done=[False]*s.nth; s.blocked=[None]*s.nth
        s.nextidx=[0]*s.nth
        s.vc=[[0]*s.nth for _ in range(s.nth)]
        s.chain=defaultdict(list)     # loc -> [(stamp, val, vc)]
        s.reads=defaultdict(list)     # loc -> [(vc, chainpos)]
        s.pos={}                      # stamp -> chain position
        s.execseq={}; s.seq=0
        s.view={}                     # stamp -> tuple per tid (max idx)
        s.byti={}
        for i,e in enumerate(s.g): s.byti[(e.tid,e.idx)]=i
        s.replayleft=len(s.g)
        s.forced_pick=forced_pick if (forced_pick is None or forced_pick[0]!='SPUR') else None
        s.forced_spur=forced_pick[1] if (forced_pick is not None and forced_pick[0]=='SPUR') else None
        s.nspur=sum(1 for e in s.g if e.kind=='R' and e.forced)
        s.readers=defaultdict(list)   # write stamp -> [graph index of readers executed]
        s.pruned=None
        s.bugs=[]
        s.mheld={}                    # table: mutex -> holder
        s.inst={}; s.opn=[0]*s.nth; s.pv=[[] for _ in range(s.nth)]; s.cursig={}; s.wres={}
        for t in range(s.nth):
            try: s.pend[t]=next(s.gens[t])
            except StopIteration: s.done[t]=True
    # ---- program
    def advance(s, t, ret):
        s.opn[t]+=1
        try:
            s.pend[t]=s.gens[t].send(ret)
            s.phase[t]=0
        except StopIteration:
            s.done[t]=True; s.pend[t]=None
    # ---- chain helpers
    def initval(s, loc):
        return CV0 if loc[0]=='c' else (0 if loc[0]=='k' else 'free')
    def endval(s, loc):
        c=s.chain[loc]
        if c: return c[-1][1]
        return s.initval(loc)
    def valat(s, loc, p):
        if p<0: return s.initval(loc)
        return s.chain[loc][p][1]
    def stampat(s, loc, p):
        return INIT if p<0 else s.chain[loc][p][0]
    def hb(s, vc, t):   # is the event with clock vc (of some thread) before thread t's current point
        cur=s.vc[t]
        return all(vc[i]<=cur[i] for i in range(s.nth))
    def candidates(s, t, loc):
        c=s.chain[loc]
        b=-1
        for p in range(len(c)-1,-1,-1):
            if s.hb(c[p][2], t): b=p; break
        for (vc,p) in s.reads[loc]:
            if p>b and s.hb(vc, t): b=p
        return list(range(b, len(c)))   # positions; -1 = init
    # ---- events
    def tick(s, t):
        s.vc[t][t]+=1
    def begin(s, t, kind, loc):
        idx=s.nextidx[t]; s.nextidx[t]+=1
        gi=s.byti.get((t,idx))
        if gi is not None:
            e=s.g[gi]
            if e.kind!=kind or e.loc!=loc:
                raise Prune('replay mismatch')
            s.replayleft-=1
            return e, False
        if s.replayleft>0 and kind=='R':
            raise Prune('new read before replay finished')
        e=Ev(t,idx,s.frame.nextstamp,kind,loc); s.frame.nextstamp+=1
        s.g.append(e); s.byti[(t,idx)]=len(s.g)-1
        return e, True
    def finish_ev(s, e, srcview=None):
        s.execseq[e.stamp]=s.seq; s.seq+=1
        t=e.tid
        v=list(s.view[s.g[s.byti[(t,e.idx-1)]].stamp]) if e.idx>0 else [-1]*s.nth
        v[t]=e.idx
        if e.kind=='R' and e.rf is not None and e.rf!=INIT:
            sv=s.view[e.rf]
            v=[max(a,b) for a,b in zip(v,sv)]
        s.view[e.stamp]=tuple(v)
    def read(s, t, loc, what, alts_ok=None, only=None):
        """Add/replay a read; returns (event, chain position read, isnew)."""
        e,new=s.begin(t,'R',loc)
        e.what=what
        cands=s.candidates(t,loc)
        if only is not None:
            cands=[q for q in cands if only(q)]
            if not cands: raise Prune('no candidate')
        if new:
            if s.chooser:
                p=s.chooser.rf(s,t,loc,what,cands)
            else:
                p=cands[-1]
                for q in cands[:-1]:
                    if Opts.nostale and what=='resolve' and s.pend[t][0]=='wait' and not Opts.spurious and t in s.valat(loc,q)[0]:
                        continue
                    s.frame.work.append(('READALT', e.stamp, s.stampat(loc,q)))
            e.rf=s.stampat(loc,p)
        else:
            p=None
            for q in cands:
                if s.stampat(loc,q)==e.rf: p=q
            if p is None:
                raise Prune('recorded reads-from is not consistent' + (' #%d wants %s cands %s'%(e.stamp,e.rf,[s.stampat(loc,q) for q in cands]) if Opts.verbose else ''))
        s.tick(t)
        s.reads[loc].append((tuple(s.vc[t]), p))
        if e.rf!=INIT: s.readers[e.rf].append(s.byti[(t,e.idx)])
        s.finish_ev(e)
        return e,p,new
    def write(s, t, loc, val, rmw, re=None, rpos=None, aux=None, picks=None, sync=None, defer=False, forceghost=False):
        """Add/replay a write.  rmw: re is its read part, which read position rpos."""
        e,new=s.begin(t,'W',loc)
        isend = ((not rmw) or rpos==len(s.chain[loc])-1) and not forceghost
        if not new and not isend:
            raise Prune('replay mismatch (I1)')
        e.rmw=rmw; e.val=val
        if new:
            e.aux=aux
            e.forced = s.forced_pick is not None and s.forced_pick[0]==(t,e.idx)
        e.ghost = not isend
        s.tick(t)
        if sync is not None:
            s.vc[t]=[max(a,b) for a,b in zip(s.vc[t],sync)]
        if isend:
            s.chain[loc].append((e.stamp,val,tuple(s.vc[t]),(t,s.opn[t])))
            s.pos[e.stamp]=len(s.chain[loc])-1
        # porf: po only (the read part is the previous event)
        s.execseq[e.stamp]=s.seq; s.seq+=1
        v=list(s.view[s.g[s.byti[(t,e.idx-1)]].stamp]) if e.idx>0 else [-1]*s.nth
        v[t]=e.idx; s.view[e.stamp]=tuple(v)
        if new and not s.chooser:
            if picks and not e.forced and (isend or Opts.ghost_picks) and Opts.picks_first:
                for a in picks:
                    s.frame.work.append(('PICK', re.stamp, (t,e.idx), a))
            s.drv.calc_revisits(s, e)
            if picks and not e.forced and (isend or Opts.ghost_picks) and not Opts.picks_first:
                for a in picks:
                    s.frame.work.append(('PICK', re.stamp, (t,e.idx), a))
        if not isend and not defer:
            raise Prune('ghost (RMW atomicity)')
        return e
    # ---- steps
    def step(s, t):
        op=s.pend[t]; k=op[0]
        if k=='lock':
            s.do_lock(t, op[1], lambda: s.advance(t,'ok'))
        elif k=='unlock':
            m=op[1]
            assert s.mheld.get(m)==t, 'unlock by non-owner'
            s.write(t,m,'free',False)
            s.mheld[m]=None
            s.advance(t,'ok')
        elif k in ('wait','timedwait') and Opts.ticket:
            c,m=op[1],op[2]
            if s.phase[t]==0:
                assert s.mheld.get(m)==t
                s.inst[t]=s.inst.get(t,0)+1
                e,p,new=s.read(t,c,'join')
                w,sg=s.valat(c,p)
                s.write(t,c,(w+((t,s.inst[t]),),sg),True,e,p)
                s.write(t,m,'free',False); s.mheld[m]=None
                s.phase[t]=1
            elif s.phase[t]==1:
                me=(t,s.inst[t]); kl=('k',)+me
                timed = k=='timedwait' or Opts.spurious
                # untimed: only the notify's write lets it go (a stale 0 would block: dropped)
                e,p,new=s.read(t,kl,'ticket', only=(None if timed else (lambda q: s.valat(kl,q)==1)))
                if s.valat(kl,p)==1:
                    s.wres[t]='ok'; s.phase[t]=2; s.pv[t].append(('woken',c,s.chain[kl][p][3]))
                else:
                    s.phase[t]=1.5
                    if s.chooser: s.step(t)     # the enumerator takes the timed resolve as one atomic step
            elif s.phase[t]==1.5:
                me=(t,s.inst[t])
                e,p,new=s.read(t,c,'leave', only=lambda q: me in s.valat(c,q)[0])
                w,sg=s.valat(c,p)
                s.write(t,c,(tuple(x for x in w if x!=me),sg),True,e,p)
                s.wres[t]='timeout' if k=='timedwait' else 'ok'; s.phase[t]=2; s.pv[t].append(('left',c))
            else:
                s.do_lock(t, m, lambda: s.advance(t, s.wres[t]))
        elif k in ('signal','broadcast') and Opts.ticket:
            c=op[1]
            e,p,new=s.read(t,c,'notify')
            w,sg=s.valat(c,p)
            if not w: s.pv[t].append(('notify',c,(),None))
            else:
                if k=='broadcast':
                    victims=list(w); we=s.write(t,c,((),sg),True,e,p,defer=True)
                    s.pv[t].append(('notify',c,tuple(sorted(x[0] for x in w)),'all'))
                else:
                    gi=s.byti.get((t,e.idx+1))
                    if gi is not None:
                        a=s.g[gi].aux; picks=None
                        if a not in w: raise Prune('replay mismatch (pick)')
                    elif s.forced_pick is not None and s.forced_pick[0]==(t,e.idx+1):
                        a=s.forced_pick[1]; picks=None
                        if a not in w: raise Prune('forced pick not waiting')
                    elif s.chooser:
                        a=s.chooser.pick(s,t,w); picks=None
                    else:
                        a=w[0]; picks=[x for x in w[1:]]
                    victims=[a]
                    we=s.write(t,c,(tuple(x for x in w if x!=a),sg),True,e,p,aux=a,picks=picks,defer=True)
                    s.pv[t].append(('notify',c,tuple(sorted(x[0] for x in w)),a[0]))
                for v in victims:
                    s.write(t,('k',)+v,1,False,forceghost=we.ghost,defer=True)
                if we.ghost: raise Prune('ghost (RMW atomicity)')
            s.advance(t,'ok')
        elif k in ('wait','timedwait'):
            c,m=op[1],op[2]
            if s.phase[t]==0:
                assert s.mheld.get(m)==t
                e,p,new=s.read(t,c,'join')
                w,sg=s.valat(c,p)
                s.write(t,c,(w+(t,),sg),True,e,p)
                rel=s.write(t,m,'free',False); s.mheld[m]=None
                s.phase[t]=1
                if Opts.spur_budget and k=='wait' and not s.chooser and s.byti.get((t,s.nextidx[t])) is None \
                        and s.nspur<Opts.spur_budget and s.replayleft==0 and s.forced_spur!=(t,s.nextidx[t]):
                    s.frame.work.append(('SPUR', s.g[-1].stamp, (t,s.nextidx[t])))
            elif s.phase[t]==1:
                timed = k=='timedwait' or Opts.spurious or s.spur_here(t)
                e,p,new=s.read(t,c,'resolve')
                if s.spur_here(t,e.idx):
                    if new: s.nspur+=1
                    e.forced=True
                w,sg=s.valat(c,p)
                if t in sg:
                    s.write(t,c,(w,sg-{t}),True,e,p)
                    s.wres[t]='ok'; s.phase[t]=2; s.pv[t].append(('woken',c,s.cursig.get((c,t))))
                elif t in w:
                    if timed:
                        s.write(t,c,(tuple(x for x in w if x!=t),sg),True,e,p)
                        s.wres[t]='timeout' if k=='timedwait' else 'ok'; s.phase[t]=2; s.pv[t].append(('left',c))
                    else:
                        s.blocked[t]=(c,p)
                else:
                    raise Prune('resolve reads a state without the thread')
            else:
                s.do_lock(t, m, lambda: s.advance(t, s.wres[t]))
        elif k in ('signal','broadcast'):
            c=op[1]
            e,p,new=s.read(t,c,'notify')
            w,sg=s.valat(c,p)
            if not w: s.pv[t].append(('notify',c,(),None))
            if w:
                if k=='broadcast':
                    s.write(t,c,((),sg|set(w)),True,e,p)
                    for x in w: s.cursig[(c,x)]=(t,s.opn[t])
                    s.pv[t].append(('notify',c,tuple(sorted(w)),'all'))
                else:
                    gi=s.byti.get((t,e.idx+1))
                    if gi is not None:
                        a=s.g[gi].aux                       # replay: recorded pick
                        if a not in w: raise Prune('replay mismatch (pick)')
                        picks=None
                    elif s.forced_pick is not None and s.forced_pick[0]==(t,e.idx+1):
                        a=s.forced_pick[1]; picks=None
                        if a not in w: raise Prune('forced pick not waiting')
                    elif s.chooser:
                        a=s.chooser.pick(s,t,w); picks=None
                    else:
                        a=w[0]; picks=[x for x in w[1:]]
                    s.write(t,c,(tuple(x for x in w if x!=a),sg|{a}),True,e,p,aux=a,picks=picks)
                    s.cursig[(c,a)]=(t,s.opn[t])
                    s.pv[t].append(('notify',c,tuple(sorted(w)),a))
            s.advance(t,'ok')
        elif k=='bug':
            s.bugs.append(op[1]); s.advance(t,'ok')
        else:
            raise Exception('bad op %r'%(op,))
    def do_lock(s, t, m, cont):
        e,p,new=s.read(t,m,'lock')
        v=s.valat(m,p)
        if v=='free':
            sync = s.chain[m][p][2] if p>=0 else None
            s.write(t,m,('held',t),True,e,p,sync=sync)
            s.pv[t].append(('lock',m,s.chain[m][p][3] if p>=0 else 'init'))
            s.mheld[m]=t
            cont()
        else:
            s.blocked[t]=(m,p)
    # ---- scheduling
    def run(s):
        try:
            while True:
                t=s.select()
                if t is None: break
                s.step(t)
        except Prune as p:
            s.pruned=str(p)
        return s
    def spur_here(s, t, idx=None):
        if idx is None: idx=s.nextidx[t]
        gi=s.byti.get((t,idx))
        if gi is not None and s.g[gi].kind=='R' and s.g[gi].forced: return True
        if s.forced_spur==(t,idx): return True
        if s.chooser and getattr(s,'spur_now',None)==t: return True
        return False
    def lazy_ready(s, t):
        """lazy mode / enumerator: can the thread's next step run against the chain end?"""
        op=s.pend[t]; k=op[0]
        if k=='lock' or (k in('wait','timedwait') and s.phase[t]==2):
            m=op[1] if k=='lock' else op[2]
            return s.endval(m)=='free'
        if k in ('wait','timedwait') and s.phase[t]==1.5:
            return (t,s.inst[t]) in s.endval(op[1])[0]
        if k in ('wait','timedwait') and s.phase[t]==1:
            if Opts.ticket:
                return k=='timedwait' or Opts.spurious or s.endval(('k',t,s.inst[t]))==1
            w,sg=s.endval(op[1])
            return t in sg or k=='timedwait' or Opts.spurious or s.spur_here(t)
        return True
    def select(s):
        if s.replayleft>0:
            best=None
            for t in range(s.nth):
                if s.done[t] or s.blocked[t]: continue
                gi=s.byti.get((t,s.nextidx[t]))
                if gi is None or gi>=len(s.g): continue
                e=s.g[gi]
                if e.kind=='R' and e.rf!=INIT and e.rf not in s.execseq: continue
                if best is None or e.stamp<best[0]: best=(e.stamp,t)
            if best is None:
                raise Prune('replay cannot make progress')
            return best[1]
        if s.chooser:
            s.spur_now=None
            r=[t for t in range(s.nth) if not s.done[t] and s.lazy_ready(t)]
            sp=[]
            if Opts.spur_budget and s.nspur<Opts.spur_budget:
                sp=[t for t in range(s.nth) if not s.done[t] and t not in r and s.pend[t][0]=='wait' and s.phase[t]==1]
            if not r and not sp: return None
            x=s.chooser.choose(len(r)+len(sp))
            if x<len(r): return r[x]
            s.spur_now=sp[x-len(r)]; s.nspur+=1
            return s.spur_now
        for t in range(s.nth):
            if s.done[t] or s.blocked[t]: continue
            if not Opts.eager:
                op=s.pend[t]
                if op[0] in ('wait','timedwait') and s.phase[t]==1 and not s.lazy_ready(t):
                    continue
            return t
        return None
    # ---- result
    def status(s):
        if s.pruned: return 'pruned'
        if all(s.done): return 'complete'
        # deadlock: every unfinished thread truly blocked against the chain end
        for t in range(s.nth):
            if s.done[t]: continue
            if s.blocked[t]:
                loc,p=s.blocked[t]
                if p!=len(s.chain[loc])-1: return 'blocked'
            else:
                if s.lazy_ready(t): return 'blocked'   # (cannot happen)
        return 'deadlock'
    def canon(s):
        out=[]
        for t in range(s.nth):
            l=[]
            i=0
            while (t,i) in s.byti:
                e=s.g[s.byti[(t,i)]]; i+=1
                if e.kind=='R':
                    if e.rf==INIT: src='init'
                    else:
                        w=[x for x in s.g if x.stamp==e.rf][0]; src=(w.tid,w.idx)
                    l.append(('R',e.loc,e.what+('!' if e.forced else ''),src))
                else:
                    l.append(('W',e.loc,e.aux))
            # strip the probe of a blocked thread
            if s.blocked[t]: l=l[:-1]
            out.append(tuple(l))
        return tuple(out)
    def outcome(s):
        return (s.status(), tuple(sorted(s.shared.items())), tuple(s.bugs),
                tuple(t for t in range(s.nth) if not s.done[t]))

class Driver:
    def __init__(s, prog):
        s.prog=prog
        s.stats=defaultdict(int)
        s.graphs=defaultdict(dict)   # status -> canon -> count
        s.outcomes=defaultdict(int)
        s.log=[]
    # -- maximal extension / revisits (after trust.cc)
    def in_view(s, view, e): return view[e.tid]>=e.idx
    def max_kept(s, ex, loc, rstamp, wview, wev):
        best=INIT
        for e in ex.g:
            if e.kind!='W' or e.loc!=loc or e is wev or e.ghost: continue
            if e.stamp not in ex.execseq: continue
            if e.stamp<=rstamp or s.in_view(wview,e):
                if e.stamp>best: best=e.stamp
        return best
    def maximal(s, ex, rgi, wev, wview):
        g=ex.g; r=g[rgi]
        for ei in range(rgi, len(g)):
            e=g[ei]
            if e is wev: continue
            if e.stamp not in ex.execseq: continue
            deleted = ei!=rgi and not s.in_view(wview,e)
            if ei!=rgi and not deleted: continue
            if not e.rev: return False,True,'not revisitable'
            if e.kind=='W':
                if any(x<ei for x in ex.readers[e.stamp]): return False,True,'deleted write read by earlier read'
                if e.forced: return False,True,'non-default pick'
            else:
                if e.forced: return False,True,'spurious wakeup'
                expect=None; via=True
                if ei!=rgi:
                    for j in range(ei-1, rgi, -1):
                        x=g[j]
                        if x.kind=='W' and x.loc==e.loc and x.stamp in ex.execseq and not s.in_view(wview,x) and x is not wev:
                            if ex.execseq[x.stamp]<ex.execseq[e.stamp]:
                                expect=x.stamp; via=False
                            break
                if expect is None:
                    expect=s.max_kept(ex,e.loc,r.stamp,wview,wev)
                if expect!=e.rf:
                    return False,(not via),'read #%d reads %s, maximal %s'%(e.stamp,e.rf,expect)
        return True,False,''
    def calc_revisits(s, ex, wev):
        g=ex.g; wview=ex.view[wev.stamp]
        wgi=len(g)-1
        assert g[wgi] is wev
        for ri in range(wgi-1,-1,-1):
            r=g[ri]
            if r.kind!='R' or r.loc!=wev.loc or r.stamp not in ex.execseq: continue
            if s.in_view(wview,r): continue
            if r.what=='leave':
                if not any(x[0]==r.tid for x in wev.val[0]): continue
            if Opts.park and r.what=='resolve':
                # park rule: only the write that lets the waiter go revisits its probe
                w,sg=wev.val
                if r.tid not in sg: continue
            ok,mono,why=s.maximal(ex,ri,wev,wview)
            if Opts.verbose>=3: print('   revisit #%d by #%d: %s'%(r.stamp,wev.stamp,'yes' if ok else why))
            if not ok:
                if mono: break
                continue
            ex.frame.work.append(('BACKREV', r.stamp, wev.stamp, wview))
    # -- exploration
    def explore(s, limit=2000000):
        root=Frame(); stack=[root]
        forced=None
        n=0
        while True:
            f=stack[-1]
            ex=Exec(s,s.prog,f,forced).run()
            forced=None
            st=ex.status(); s.stats[st]+=1; n+=1
            if st=='pruned': s.stats['pruned: '+ex.pruned]+=1
            if st in ('complete','deadlock'):
                c=ex.canon(); s.graphs[st][c]=s.graphs[st].get(c,0)+1
            if st!='pruned': s.outcomes[ex.outcome()]+=1
            if Opts.verbose>=2:
                print('exec %d: %s %s'%(n,st,ex.pruned or '')); s.dump(ex)
            if n>=limit: print('LIMIT'); break
            ok=False
            while not ok:
                while stack and not stack[-1].work:
                    stack.pop()
                if not stack: return s
                f=stack[-1]
                w=f.work.pop()
                if w[0]=='READALT':
                    s.cut(f,w[1])
                    [e for e in f.graph if e.stamp==w[1]][0].rf=w[2]
                    ok=True
                elif w[0]=='SPUR':
                    s.cut(f,w[1]); forced=('SPUR',w[2]); ok=True
                elif w[0]=='PICK':
                    s.cut(f,w[1]); forced=(w[2],w[3]); ok=True
                else:
                    _,rstamp,wstamp,view=w
                    s.cut(f,wstamp)
                    if not any(e.stamp==wstamp for e in f.graph):
                        s.stats['BROKEN backrev: its write was cut away']+=1
                        continue
                    nf=Frame(); nf.nextstamp=f.nextstamp
                    for e in f.graph:
                        inv=s.in_view(view,e)
                        if e.stamp>rstamp and not inv: continue
                        e2=e.copy()
                        if inv: e2.rev=False
                        if e2.stamp==rstamp: e2.rf=wstamp
                        e2.ghost=False
                        nf.graph.append(e2)
                    stack.append(nf); ok=True
        return s
    def cut(s, f, stamp):
        f.graph=[e for e in f.graph if e.stamp<=stamp]
    def dump(s, ex):
        for e in ex.g:
            print('   #%d T%d.%d %s %s %s rf=%s val=%s aux=%s%s%s'%(e.stamp,e.tid,e.idx,e.kind,e.loc,e.what,e.rf,e.val,e.aux,' FORCED' if e.forced else '',' GHOST' if e.ghost else ''))
    def report(s, name):
        dup=sum(1 for st in s.graphs for c,k in s.graphs[st].items() if k>1)
        print('%s: complete=%d deadlock=%d blocked=%d pruned=%d  (distinct complete=%d deadlock=%d, duplicated graphs=%d)'%(
            name, s.stats['complete'], s.stats['deadlock'], s.stats['blocked'], s.stats['pruned'],
            len(s.graphs['complete']), len(s.graphs['deadlock']), dup))
        for k,v in sorted(s.stats.items()):
            if k.startswith('pruned:') or k.startswith('BROKEN'): print('    %s: %d'%(k,v))

# ---------------- brute force over the same encoding ----------------
class Chooser:
    def __init__(s): s.seq=[]; s.i=0; s.ar=[]
    def choose(s, n):
        if s.i<len(s.seq):
            c=s.seq[s.i]
        else:
            c=0; s.seq.append(0)
        if s.i<len(s.ar): s.ar[s.i]=n
        else: s.ar.append(n)
        s.i+=1
        return c
    def thread(s, ex, r): return r[s.choose(len(r))]
    def rf(s, ex, t, loc, what, cands):
        end=cands[-1]
        if what=='notify':
            ok=[p for p in cands if p==end or not ex.valat(loc,p)[0]]
            return ok[s.choose(len(ok))]
        return end
    def pick(s, ex, t, w): return w[s.choose(len(w))]
    def nextseq(s):
        s.seq=s.seq[:s.i]; s.ar=s.ar[:s.i]
        while s.seq and s.seq[-1]+1>=s.ar[-1]:
            s.seq.pop(); s.ar.pop()
        if not s.seq: return False
        s.seq[-1]+=1; s.i=0
        return True

def project(c):
    """pthread-level identity: drop the order of consumes/leaves among cv events.
    Keep mutex rf, and per notify the state it saw is recomputed by the caller."""
    return c

def brute(prog, limit=3000000):
    ch=Chooser()
    graphs=defaultdict(set); outcomes=defaultdict(int); proj=defaultdict(set)
    n=0
    while True:
        f=Frame()
        ex=Exec(None,prog,f,None,ch).run()
        st=ex.status()
        assert st in('complete','deadlock'), (st, ex.pruned)
        graphs[st].add(ex.canon()); outcomes[ex.outcome()]+=1
        proj[st].add(pthread_view(ex))
        n+=1
        if n>=limit: print('LIMIT'); break
        if not ch.nextseq(): break
    return graphs, outcomes, proj, n

def pthread_view(ex):
    """What a pthread-level observer distinguishes: the mutex order (which
    release each lock follows), for each notify the set of waiters it saw and
    its victim(s), for each wait how it ended (which notify, or it left)."""
    return tuple(tuple(l) for l in ex.pv)

def check(name, prog, **kw):
    for k,v in kw.items(): setattr(Opts,k,v)
    d=Driver(prog).explore()
    d.report(name)
    g,o,pj,n=brute(prog)
    print('   brute force (same encoding): %d interleavings; consistent graphs: complete=%d deadlock=%d; pthread-level: complete=%d deadlock=%d'%(
        n,len(g['complete']),len(g['deadlock']),len(pj['complete']),len(pj['deadlock'])))
    for st in ('complete','deadlock'):
        a=set(d.graphs[st]); b=g[st]
        if a!=b:
            print('   MISMATCH %s: TruSt-only=%d, missed=%d'%(st,len(a-b),len(b-a)))
            if Opts.verbose>=1:
                for c in list(b-a)[:2]:
                    print('     missed:'); [print('       T%d %s'%(t,x)) for t,x in enumerate(c)]
    oa=set(k for k in d.outcomes if k[0]!='blocked'); ob=set(o)
    print('   outcomes: TruSt %d, brute %d%s'%(len(oa),len(ob),'' if oa==ob else '  OUTCOME MISMATCH missed=%s extra=%s'%(ob-oa,oa-ob)))
    for k in sorted(ob, key=str): print('      ',k, 'x%d(brute interleavings)'%o[k])
    return d
