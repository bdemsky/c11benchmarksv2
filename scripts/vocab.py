#!/usr/bin/env python3
"""Reword markdown prose to verification vocabulary.

vocab.py [--dry] FILE...   Rewrites prose only: inline `code`, fenced code
blocks, URLs and identifiers/file names (words joined by . / _ or a
following -x.c) are left alone. Prints a count per file.
"""
import re
import sys

DET = r'(?:it|them|the|a|an|this|that|these|those|each|every|all|onward|onwards|again|first|more|longer|program|programs|workload|workloads)'

# (pattern, replacement) in order; patterns are case-insensitive, replacement case follows the match's first letter.
RULES = [
    (r'non-malicious', 'ordinary'),
    (r'fuzz(?:ing)?[- ]modes?', 'randomized mode'),
    (r'fuzz(?:ing)? campaigns', 'randomized runs'),
    (r'fuzz(?:ing)? campaign', 'randomized run'),
    (r'fuzz(?:ing)? runs', 'randomized runs'),
    (r'fuzz(?:ing)? run', 'randomized run'),
    (r'fuzz(?:ing)? trials', 'randomized trials'),
    (r'fuzz(?:ing)? trial', 'randomized trial'),
    (r'fuzz(?:ing)? budget', 'randomized-run budget'),
    (r'fuzz(?:ing)? phase', 'randomized phase'),
    (r'fuzz(?:ing)? workers', 'randomized-run workers'),
    (r'fuzz(?:ing)? worker', 'randomized-run worker'),
    (r'fuzz(?:ing)? executions', 'randomized executions'),
    (r'fuzz(?:ing)? execution', 'randomized execution'),
    (r'whole-program fuzz(?:ing)?', 'whole-program randomized execution'),
    (r'fuzzing', 'randomized execution'),
    (r'fuzzers', 'random testers'),
    (r'fuzzer', 'random tester'),
    (r'fuzzed', 'randomly executed'),
    (r'fuzzes', 'explores randomly'),
    (r'fuzz(?= ' + DET + r'\b)', 'randomly explore'),
    (r'(?<=\bto )fuzz', 'randomly explore'),
    (r'fuzz', 'randomized execution'),
    (r'injected', 'seeded'),
    (r'injecting', 'seeding'),
    (r'injection', 'seeding'),
    (r'injects', 'seeds'),
    (r'inject', 'seed'),
    (r'payloads', 'data'),
    (r'payload', 'data'),
    (r'bypassed', 'skipped'),
    (r'bypassing', 'skipping'),
    (r'bypasses', 'skips'),
    (r'bypass', 'skip'),
    (r'sandboxed', 'isolated'),
    (r'sandboxes', 'isolated environments'),
    (r'sandbox', 'isolated environment'),
    (r'exploited', 'used'),
    (r'exploiting', 'using'),
    (r'exploits', 'uses'),
    (r'exploit', 'use'),
    (r'privileges', 'permissions'),
    (r'privileged', 'elevated'),
    (r'privilege', 'permission'),
    (r'poisoned', 'filled'),
    (r'poisoning', 'filling'),
    (r'poison', 'fill'),
]
# not part of an identifier / file name / path
PRE = r'(?<![\w./`$-])'
POST = r'(?![\w/`]|\.\w|-\w*\.\w|_)'
COMPILED = [(re.compile(PRE + p + POST, re.I), r) for p, r in RULES]

SPAN = re.compile(r'(`[^`]*`|https?://\S+|\]\([^)]*\))')


def fix_case(rep, m):
    s = m.group(0)
    if s[:1].isupper():
        return rep[:1].upper() + rep[1:]
    return rep


def prose(text):
    n = 0
    for rx, rep in COMPILED:
        text, k = rx.subn(lambda m, rep=rep: fix_case(rep, m), text)
        n += k
    return text, n


def rewrite(src):
    out, total, fence = [], 0, False
    for line in src.splitlines(keepends=True):
        if line.lstrip().startswith('```'):
            fence = not fence
            out.append(line)
            continue
        if fence or line.startswith('    ') and not line.strip().startswith(('-', '*', '|')) and out and out[-1].strip() == '':
            out.append(line)
            continue
        parts = SPAN.split(line)
        for i in range(0, len(parts), 2):
            parts[i], k = prose(parts[i])
            total += k
        out.append(''.join(parts))
    return ''.join(out), total


def main():
    dry = '--dry' in sys.argv
    for f in [a for a in sys.argv[1:] if a != '--dry']:
        src = open(f).read()
        new, n = rewrite(src)
        if n:
            print(n, f)
            if not dry:
                open(f, 'w').write(new)


main()
