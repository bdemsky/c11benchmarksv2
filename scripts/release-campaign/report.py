"""Summarize one release run from the benchmark scratch directory."""
import collections, csv, hashlib, json, os, statistics, subprocess
from pathlib import Path
from cases import cases, B

def collect():
    data={}
    for directory in ('sweep','retry','frozen','measure','refs','ship'):
        for f in sorted(Path(directory).glob('*.json')):
            arm,s=f.stem.split('-')[-2:]
            if arm in ('rc','mc') and directory!='ship':
                continue
            r=json.loads(f.read_text())
            case=(r['p'],r['name'])
            if case not in cases:
                continue
            key=case,arm,int(s)
            if key in data and r['status'] in ('linkage','missing'):
                continue
            log=f.with_suffix('.log')
            raw=log.read_bytes() if log.exists() else b''
            if b'Oilpan: CagedHeap reservation' in raw: outcome='startup'
            elif b'Running 0 tests' in raw: outcome='no tests'
            elif b'out of memory for ' in raw: outcome='memory'
            elif r['status'] in ('killed','short','no-result','incomplete','missing','dependencies','linkage'): outcome=r['status']
            elif r.get('failed') or b': Failure\n' in raw or b'FAIL!' in raw: outcome='assertion'
            elif r.get('program_exit') or r.get('rc'): outcome='exit'
            elif r.get('buggy'): outcome='bug'
            elif r.get('too_long'): outcome='truncated'
            elif r.get('race_executions') or b'Race detected at location' in raw: outcome='race'
            elif r.get('external_write_executions') or b'uninstrumented code' in raw: outcome='external write'
            else: outcome='finished'
            r.update(arm=arm,trial=int(s),outcome=outcome,
                     race_log=raw.count(b'Race detected at location'),
                     external_log=int(b'uninstrumented code' in raw),
                     checker_status=r['status'])
            r['budget_met']=int(arm in ('rc','base') and r.get('executions')==r['want']
                                and r['status']=='complete' and outcome not in ('startup','no tests','memory','truncated'))
            data[key]=r
    return data

def write(name,rows,fields):
    with (out/name).open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=fields.split(),extrasaction='ignore')
        w.writeheader()
        w.writerows(rows)

def aggregate(data):
    result=[]
    for app in sorted({k[0] for k in cases}):
        jobs=[k for k in cases if k[0]==app]
        rc=[r for (k,m,s),r in data.items() if k[0]==app and m=='rc']
        native=[r for (k,m,s),r in data.items() if k[0]==app and m=='native']
        base=[r for (k,m,s),r in data.items() if k[0]==app and m=='base']
        reached=[r for r in rc if r['budget_met']]
        pairs=[]
        for k in jobs:
            ratios=[]
            for s in range(101,104):
                a,b=[data.get((k,m,s)) for m in ['rc','base']]
                if a and b and a['budget_met'] and b['budget_met'] and a['want']==b['want']:
                    ratios.append(a['elapsed']/b['elapsed'])
            if ratios:
                pairs.append(statistics.median(ratios))
        result.append(dict(project=app,filters=len(jobs),native_ok=sum(r['outcome']=='finished' for r in native),
            runs=len(rc),met=len(reached),baseline_runs=len(base),baseline_met=sum(r['budget_met'] for r in base),
            executions=sum(r['executions'] for r in reached),buggy=sum(r['buggy'] for r in reached),
            racy=sum(r['race_executions'] for r in reached),external=sum(r['external_write_executions'] for r in reached),
            nonzero=sum(bool(r['program_exit']) for r in reached),assertions=sum(r['outcome']=='assertion' for r in reached),
            matched=len(pairs),time_ratio=round(statistics.median(pairs),3) if pairs else ''))
    return result

def guided():
    rows=[]
    for directory,limit in [('full',0),('cap',1024)]:
        for path in sorted(Path(directory).glob('*.jsonl')):
            for line in path.read_text().splitlines():
                a=json.loads(line)
                g=a['guided'] or {}
                if g:
                    assert g['validated']==a['executions'] and not g['unchecked']
                    assert g['observe_only']==(a['mode']=='observe')
                r=dict(workload=path.stem,limit=limit,**a)
                for field in ('validated','malformed','unchecked','dropped','bounded_history','route_drops'):
                    r[field]=g.get(field)
                for field in ('witnessed','cases','pending','groups','overlap','forward','backward','attempts'):
                    r[field]=sum(e[field] for e in g['explorers']) if g else None
                for field in ('offers','target_limit','memory','points','positions'):
                    r['drop_'+field]=g.get('drop_reasons',{}).get(field)
                if g: assert r['witnessed']+r['pending']==r['forward']+r['backward']
                rows.append(r)
    return rows

def summarize(rows):
    results=[]
    for name,limit in sorted({(r['workload'],r['limit']) for r in rows}):
        trial=[r for r in rows if r['workload']==name and r['limit']==limit]
        arms=[sorted((r for r in trial if r['mode']==m),key=lambda r:r['seed']) for m in ('random','observe','guided')]
        if not all(len(group)==10 and [r['seed'] for r in group]==list(range(101,111)) for group in arms):
            print('Incomplete guided comparison',name,limit)
            continue
        random,observe,active=arms
        def total(group,field):return sum(r[field] for r in group)
        def ratio(a,b):return round(a/b,3) if b else ''
        w=total(active,'witnessed')
        v=total(observe,'witnessed')
        r=dict(workload=name,limit=limit,random_s=round(total(random,'seconds'),3),
               observe_s=round(total(observe,'seconds'),3),guided_s=round(total(active,'seconds'),3),
               observe_w=v,guided_w=w,coverage=ratio(w,v),cost=ratio(total(active,'seconds'),total(random,'seconds')),
               rate=ratio(w*total(random,'seconds'),v*total(active,'seconds')),
               wins=sum(a['witnessed']>b['witnessed'] for a,b in zip(active,observe)))
        for arm,group in zip(('random','observe','guided'),arms):
            for key in ['race_executions','buggy','executions']+([] if arm=='random' else ['dropped','bounded_history','cases','overlap']):
                r[arm+'_'+key]=total(group,key)
        results.append(r)
    return results

out=Path('evidence')
if __name__=='__main__':
    out.mkdir(exist_ok=True)
    data=collect()
    rows=[data[k] for k in sorted(data)]
    for k in cases:
        for m in ('native','rc','base'):
            if (k,m,101) not in data: print('Missing',k,m)
    write('runs.csv',rows,'p name arm trial seed epoch want executions complete buggy too_long blocked pruned race_executions first_race_execution external_write_executions program_exit rc checker_status outcome budget_met elapsed passed failed race_log external_log sc_model porf_acyclic stopped')
    summary=aggregate(data)
    write('applications.csv',summary,' '.join(summary[0]))
    g=guided()
    write('guided.csv',g,'workload limit mode seed seconds executions buggy race_executions first_race_execution external_write_executions program_exit validated unchecked malformed dropped bounded_history route_drops drop_offers drop_target_limit drop_memory drop_points drop_positions witnessed cases pending groups overlap forward backward attempts')
    grouped=summarize(g)
    if grouped:write('comparison.csv',grouped,' '.join(grouped[0]))
    print(len(cases),'filters',len(data),'observations',len(grouped),'guided comparisons')
    print(collections.Counter(r['outcome'] for r in rows if r['arm']=='rc'))

def timings():
    bykey=collections.defaultdict(dict)
    for path in sorted(Path('paired').glob('*.json')):
        row=json.loads(path.read_text())
        key=row['p'],row['name'],row['trial'] if 'trial' in row else int(path.stem.split('-')[-1])
        bykey[key][row['arm']]=row
    pairs=[]
    for (p,n,seed),d in sorted(bykey.items()):
        if set(d) != {'base','rc'}:
            print('Missing timing arm',p,n,seed)
            continue
        a,b=d['rc'],d['base']
        ok=a['want']==b['want'] and all(r['status']=='complete' and r.get('executions')==r['want'] for r in (a,b))
        pairs.append(dict(project=p,name=n,seed=seed,budget=a['want'],rc_s=a['elapsed'],base_s=b['elapsed'],
                          ratio=a['elapsed']/b['elapsed'] if ok else '',rc_status=a['status'],base_status=b['status'],
                          rc_exit=a['rc'],base_exit=b['rc'],rc_buggy=a.get('buggy'),base_buggy=b.get('buggy')))
    if pairs:write('paired.csv',pairs,' '.join(pairs[0]))
    return pairs

if __name__=='__main__':
    timings()
