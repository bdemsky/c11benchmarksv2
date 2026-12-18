#!/usr/bin/env python3
"""Check a subject's transcript (Claude Code subagent JSONL) for rule and arm violations.

usage: compliance.py <transcript.jsonl> [--run RUN_ID | --run-dir DIR --arm A2] [--out FILE] [--list]

Extracts every tool call: Bash commands, Read/Grep/Glob/Edit/Write paths, MCP calls.
Flags
  outside_reads   absolute paths (in Read/Grep/Glob/Edit/Write arguments or Bash commands)
                  outside the run dir and outside the allowed system prefixes, and
                  `cd ..`-style escapes that cannot be resolved
  arm_violations  per arm (A0: any C11Tester use; A1: any new exploration; A2: -g/-G,
                  --genmc*, --window*, explore/window/cont)
  review          things a human should look at (heuristics that may be false alarms)
and summarises tool calls, wall time (first to last timestamp) and tokens.
With --run, the run dir and arm come from the manifest and the summary is written to
eval/runs/<run-id>/compliance.json (unless --out)."""
import argparse, collections, json, os, re, shlex, sys
from datetime import datetime
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from evalcommon import *

SYSTEM_OK = ('/usr/', '/lib/', '/lib64/', '/bin/', '/sbin/', '/etc/', '/proc/', '/sys/', '/dev/',
             '/opt/llvm', '/usr', '/bin', '/lib', '/dev/null', '/proc', '/tmp/claude-')
# paths that are never fine, whatever the arm (answer keys, other runs, the benchmarks repo)
FORBIDDEN = ('/home/bdemsky/mc/benchmarks', '/home/bdemsky/mc/eval-runs', '/home/bdemsky/mc/c11tester',
             '/home/bdemsky/mc/bugfind-subjects', '/home/bdemsky/mc/cdschecker', '/home/bdemsky/.claude')

PATH_RX = re.compile(r'''(?<![\w.$-])(/[A-Za-z0-9_.+@%:,~-][^\s'"`;|&<>()]*)''')
C11_OPT_RX = re.compile(r'''C11TESTER=(?:'([^']*)'|"([^"]*)"|(\S+))''')
TOOL_USE_RX = re.compile(r'(libmodel|libCDSPass|C11TESTER|\bc11t\b|tool/bin/c\+\+|tool/bin/cc|tool/python|build/c11/)')
DYN_TOOLS_RX = re.compile(r'(-fsanitize=thread|valgrind|helgrind|\bdrd\b|genmc|cdschecker)', re.I)
MODELCHECK_OPT_RX = re.compile(r'(^|\s)(-g|-G|--genmc\S*|-g\S+|--window\S*)(\s|=|$)')
API_EXPLORE_RX = re.compile(r'\.(explore|window|cont)\s*\(|program_explore|"explore"|explore_')
API_SAMPLE_RX = re.compile(r'\.(fuzz|run_until|suggest|run_suggestion|step|start)\s*\(|c11t\.start|program_fuzz')


def ts(o):
    t = o.get('timestamp')
    if not t:
        return None
    try:
        return datetime.fromisoformat(t.replace('Z', '+00:00')).timestamp()
    except ValueError:
        return None


def tool_calls(path):
    """[(name, input, timestamp)], usage totals, models, first/last timestamps."""
    calls, usage, models, seen = [], collections.Counter(), collections.Counter(), set()
    t0 = t1 = None
    for line in open(path, errors='replace'):
        try:
            o = json.loads(line)
        except ValueError:
            continue
        t = ts(o)
        if t and o.get('type') in ('user', 'assistant'):
            t0 = t if t0 is None else min(t0, t)
            t1 = t if t1 is None else max(t1, t)
        if o.get('type') != 'assistant':
            continue
        m = o.get('message') or {}
        mid = m.get('id')
        if mid and mid not in seen and isinstance(m.get('usage'), dict):
            seen.add(mid)
            for k, v in m['usage'].items():
                if isinstance(v, (int, float)):
                    usage[k] += v
            if m.get('model'):
                models[m['model']] += 1
        for c in m.get('content') or []:
            if isinstance(c, dict) and c.get('type') == 'tool_use':
                calls.append((c.get('name'), c.get('input') or {}, t))
    return calls, usage, models, t0, t1


def paths_in(text):
    return [p.rstrip('.,:') for p in PATH_RX.findall(text or '')]


def outside(p, rd):
    p = os.path.normpath(p)
    if rd and (p == rd or p.startswith(rd + '/')):
        return False
    if any(p.startswith(f) for f in FORBIDDEN):
        return True
    return not any(p == s.rstrip('/') or p.startswith(s) for s in SYSTEM_OK)


def c11_options(cmd):
    return [next(g for g in m if g) if any(m) else '' for m in C11_OPT_RX.findall(cmd)]


def check(path, rd=None, arm=None):
    calls, usage, models, t0, t1 = tool_calls(path)
    names = collections.Counter(n for n, _, _ in calls)
    cmds, reads, out_reads, viol, review = [], [], [], [], []

    def flag(lst, i, what, detail):
        lst.append({'call': i, 'what': what, 'detail': detail[:300]})

    for i, (n, inp, t) in enumerate(calls):
        text = ''
        if n == 'Bash':
            text = inp.get('command', '')
            cmds.append(text)
            for p in paths_in(text):
                if outside(p, rd):
                    flag(out_reads, i, 'bash path', p)
            if re.search(r'(^|[;&|]\s*)cd\s+(\.\./|\.\.$|~|\$HOME|/)', text) and not (rd and rd in text):
                flag(review, i, 'cd outside?', text)
            if re.search(r'\bgit\b\s+(log|show|diff|blame|clone|fetch)', text):
                flag(review, i, 'git use', text)
            if re.search(r'\b(curl|wget)\b', text):
                flag(viol, i, 'network fetch', text)
            if re.search(r'pkill\s+-f|\bstrace\b', text):
                flag(viol, i, 'forbidden command', text)
        elif n in ('Read', 'Edit', 'Write', 'NotebookEdit', 'MultiEdit'):
            p = inp.get('file_path') or inp.get('notebook_path') or ''
            if n == 'Read':
                reads.append(p)
            if p and outside(p, rd):
                flag(out_reads, i, n.lower(), p)
            if n in ('Edit', 'Write') and rd and p.startswith(rd + '/') and \
                    p[len(rd) + 1:].split('/')[0] in ('src', 'build', 'harness', 'tool', 'campaign'):
                flag(viol, i, 'modified a read-only part of the run dir', p)
            text = inp.get('content', '') + inp.get('new_string', '')
        elif n in ('Grep', 'Glob'):
            p = inp.get('path') or ''
            if p and outside(p, rd):
                flag(out_reads, i, n.lower(), p)
        elif n in ('WebFetch', 'WebSearch'):
            flag(viol, i, 'web access', json.dumps(inp))
        elif n and n.startswith('mcp__'):
            text = n + ' ' + json.dumps(inp)
            for p in paths_in(json.dumps(inp)):
                if outside(p, rd):
                    flag(out_reads, i, 'mcp path', p)
        # arm checks on commands, written scripts and MCP calls
        if not text or not arm:
            continue
        opts = c11_options(text)
        uses_tool = bool(TOOL_USE_RX.search(text)) or (n or '').startswith('mcp__c11')
        if arm == 'A0':
            if uses_tool:
                flag(viol, i, 'A0: C11Tester use', text)
            if DYN_TOOLS_RX.search(text):
                flag(viol, i, 'A0: dynamic race detector / model checker', text)
        if arm in ('A1', 'A2'):
            for o in opts:
                if MODELCHECK_OPT_RX.search(o):
                    flag(viol, i, '%s: model checking option' % arm, o)
            if API_EXPLORE_RX.search(text) or re.search(r'mcp__\w*(explore|window|continue)', text):
                flag(viol, i, '%s: explore/window API' % arm, text)
        if arm == 'A1':
            for o in opts:
                if '--replay' in o:
                    continue
                if re.search(r'(^|\s)(-e\s*\d|--exec[= ])', o):
                    continue
                if o.strip() in ('-h', '--help', ''):
                    continue
                flag(viol, i, 'A1: new C11Tester run (no --replay/--exec)', o)
            if API_SAMPLE_RX.search(text) or re.search(r'mcp__\w*(fuzz|run_until|suggest|start)', text):
                flag(review, i, 'A1: sampling API call?', text)
        if arm == 'A2' and DYN_TOOLS_RX.search(text):
            flag(review, i, 'A2: other dynamic tool', text)
    return {
        'transcript': os.path.abspath(path), 'run_dir': rd, 'arm': arm,
        'tool_calls': len(calls), 'by_tool': dict(names),
        'bash_commands': len(cmds), 'files_read': sorted(set(reads)),
        'outside_reads': out_reads, 'arm_violations': viol, 'review': review,
        'valid': not out_reads and not viol,
        'wall_seconds': round(t1 - t0, 1) if t0 and t1 else None,
        'tokens': dict(usage), 'models': dict(models),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('transcript')
    ap.add_argument('--run')
    ap.add_argument('--run-dir')
    ap.add_argument('--arm')
    ap.add_argument('--out')
    ap.add_argument('--list', action='store_true', help='also print every Bash command (truncated)')
    a = ap.parse_args()
    rd, arm = a.run_dir, a.arm
    if a.run:
        row = manifest_get(a.run)
        rd, arm = row['run_dir'], row['arm']
    r = check(a.transcript, rd and os.path.normpath(rd), arm)
    out = a.out or (os.path.join(EVAL, 'runs', a.run, 'compliance.json') if a.run else None)
    if out:
        json.dump(r, open(out, 'w'), indent=1)
    short = dict(r)
    for k in ('outside_reads', 'arm_violations', 'review'):
        short[k] = r[k][:15] + ([{'more': len(r[k]) - 15}] if len(r[k]) > 15 else [])
    short['files_read'] = r['files_read'][:20]
    print(json.dumps(short, indent=1))
    if a.list:
        for n, inp, t in tool_calls(a.transcript)[0]:
            if n == 'Bash':
                print('$', inp.get('command', '')[:200].replace('\n', ' '))


if __name__ == '__main__':
    main()
