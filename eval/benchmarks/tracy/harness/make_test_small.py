#!/usr/bin/env python3
"""Size-reduce tracy tests/tracy/test.cpp (protocol option (a): fewer threads, bounded
iterations; nothing else changed).
  * every `for(;;)` loop -> `for( int it_ = 0; it_ < TEST_ITERS; ++it_ )`
  * main() starts only the threads listed in KEEP, then joins them after its own
    (now bounded) frame loop and returns 0.
Usage: make_test_small.py <in test.cpp> <out test_small.cpp>"""
import re, sys
KEEP = {"t1", "t5", "t6"}          # TestFunction, Lock1, Lock2
src = open(sys.argv[1]).read()
src = src.replace("for(;;)", "for( int it_ = 0; it_ < TEST_ITERS; ++it_ )")
src = "#ifndef TEST_ITERS\n#define TEST_ITERS 2\n#endif\n" + src
out, kept = [], []
for line in src.split("\n"):
    m = re.match(r"\s*auto (t\d+) = std::thread\(", line)
    if m and m.group(1) not in KEEP:
        out.append("//[size-reduced] " + line.strip())
        continue
    if m:
        kept.append(m.group(1))
    out.append(line)
src = "\n".join(out)
# join kept threads at the end of main: main's last statement is the frame loop's closing brace
i = src.rindex("        FrameMark;\n    }\n}")
joins = "".join("    %s.join();\n" % t for t in kept)
src = src[:i] + "        FrameMark;\n    }\n" + joins + "    return 0;\n}" + src[i + len("        FrameMark;\n    }\n}"):]
open(sys.argv[2], "w").write(src)
