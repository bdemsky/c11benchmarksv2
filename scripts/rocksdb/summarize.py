#!/usr/bin/env python3
"""Usage: summarize.py SUMMARY.txt...  -> one line per file: cases, executions,
mean instrumented s/execution, mean native s/run, cases with gtest failures
(failing executions), cases with race reports, buggy (model) executions."""
import sys, re
for f in sys.argv[1:]:
    n = ex = fc = fe = rc = bug = 0; tw = tn = 0.0
    for l in open(f):
        d = dict(re.findall(r'(\w+)=(\S+)', l))
        e = int(d['execs']) if d.get('execs', '?').isdigit() else int(d['gtestOK'])
        n += 1; ex += e
        w = d.get('wall', '?s')[:-1]; tw += float(w) if w != '?' else 0
        tn += float(d.get('native', '0s')[:-1] or 0)
        if int(d['gtestFAIL']): fc += 1; fe += int(d['gtestFAIL']) // 2
        if int(d['races']): rc += 1
        if d.get('buggy', '0').isdigit(): bug += int(d['buggy'])
    print(f"{f}: {n} cases, {ex} execs, {tw/ex:.3f} s/exec instr, {tn/n:.3f} s native, "
          f"{fc} cases with test failures (~{fe} failing execs), {rc} cases with race reports, {bug} buggy")
