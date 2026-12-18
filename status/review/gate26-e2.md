# Gate 26: agent API step E2 — c11t package, describe, persistent sessions, MCP (agent-e2)

Reviewed: `git diff c6166a4..agent-e2` in /home/bdemsky/mc/benchmarks/wt-e2 (commits 15a2e00, fe5e263, bdfcf9d,
83aba71, db334ac, ece8778, 90794fa). Build: the worktree's libmodel.so (up to date: `make -n` had nothing to do),
with lib-next/libCDSPass.so. Baseline: wt-next / lib-next (c6166a4; the two libmodel.so files are identical).
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate26/ (`t/` is
reached through a short symlink, /tmp/claude-1000/g26, because of m1).

## Verdict

**Five majors.** None is in the protocol core. One controller, read-only clients, jobs, reattach and the
server's commands answering while a job runs all held under every test I ran.

The majors are at the edges:
- **M1, M2:** the socket's permissions, and a stale registry entry that makes c11t signal an unrelated process.
- **M3:** a path with a space, or a non-socket path, deletes the user's files.
- **M4:** the MCP `program_random` tool can hang forever and leave an orphan.
- **M5:** the idle timeout kills a running job that has no client waiting. The design (§11.1) and the guide's own
  "Jobs" bullet both promise that this cannot happen.

Randomized execution speed, `-g` and regress are unchanged. The conflicts-scene flake is not E2's: it passed 150 of 150 runs
under parallel load on agent-e2.

## Test results (all runs finished; no processes, sockets, registry entries or session directories of mine left)

| suite | result |
|---|---|
| test/regress/run.sh (`CDSPASS=lib-next`, 3 shards) | **980 passed, 0 failed** (329 + 307 + 344) |
| test/hybrid/fork-replay.sh | **29 passed, 0 failed** (rerun in full after the epoch fix) |
| test/hybrid/persist.py | ok (see m1: it needs a short TMPDIR) |
| test/hybrid/e2e-agent.py | ok |
| test/hybrid/mcp-client.py | ok |
| test/hybrid/describe-sync.py ht LIB | 37 commands, ok |
| Throughput, median of 7 alternating runs, `--seed 1` | bm-atomic -x4: base 4.877 s, e2 -1.6%; ms-queue -x3000: base 3.902 s, e2 -7.2% (noise: another agent's load); linuxrwlocks -x3000: base 3.201 s, e2 +0.6%. **Within 3%.** |

**conflicts-scene.cc flake.** The test runs a `--session-file` session, which never goes through sessionserver.cc.
E2's only change on that path is `observing` (false there) and the describe table. I built the test once per lib
and ran it with the regress options:

| lib | runs | load | passed |
|---|---|---|---|
| c6166a4 | 50 | 3 parallel, plus 3 parallel runs on agent-e2 | 50 of 50 |
| agent-e2 | 50 | 3 parallel, plus 3 parallel runs on c6166a4 | 50 of 50 |
| agent-e2 | 100 | 6 parallel | 100 of 100 |
| c6166a4 | 100 | 6 parallel | 100 of 100 |

The full regress (three shards at once) also passed it. Nothing points to E2. If it flakes again, it is load
against the 300 s budget, or something time-based that predates E2: the conflict map's periodic write, or the probe
time bound.

**Kill -9 trials** (`scratch/t/p/brk.py`; randomized execution 1500 ≈ 2.7 s; kill at a uniform 0–3 s; 20 trials each). After each
trial I counted processes by `/proc/*/exe`, the session's files, its registry entry and its own scripts directory:

| killed | job's reply | processes left | files left |
|---|---|---|---|
| the client (mid-job) | recovered by a new client's `wait(last_job)`: 20 of 20 | 0 | the registry entry (m3) |
| the server | the client gets "server closed the connection" (or the reply, if it came first); the session ends after its job | 0 | sock, json, pid and log stay until the next `c11t.sessions()`, which removes all but the `.log` (m4) |
| the session (engine) pid | `"the session's processes exited"` | 0 | `.log` (kept by design); the registry entry until the next `sessions()` |
| another session process (the execution at the cursor) | a job running then: "processes exited", everything cleaned up | 0 | when killed right after the job, just before `stop`: the scripts directory leaks (m5), 7 of 8 targeted trials |

**Programs that crash** (`scratch/t/p/crash.c`; a window over two threads; one interleaving takes the bad path):

| what the program does | result |
|---|---|
| SIGSEGV, abort() | reported as bugs (`Segmentation fault`, `Abort`), exhaustive; `random` the same |
| exit(0) | a complete execution, not a bug (as before) |
| `_exit(5)`, SIGKILL itself | the whole session ends ("execution process … run aborted"). Predates E2: c6166a4's one-shot session does the same. The persistent server reports it to the waiting client and cleans up, keeping the log. |
| spins forever without atomics | the job never ends. `JobTimeout` in Python, `busy` for others. `stop` kills it cleanly. |

**Other stress cases:**
- **Two `start()`s with the same name at once:** both return a controlling Session (m2).
- **Attach to a stale socket:** `NoSession`, and the stale files are removed.
- **Start over a stale socket:** works.
- **Busy server:** `status`, `describe`, `jobs`, `job`, `wait`, `control` all answer during a job. `wait N timeout=S`
  times out and replies.
- **A read-only client** cannot run `pick`, `observe pick`, `async state`, `stop`, `quit`, `save`, `record` or
  `expect`. `seed 5` is ignored as a header line.
- **Machine-wide idle timeout:** the session ends after `--session-idle` seconds. Its processes and directory are
  gone; its registry entry stays until the next `sessions()`.

**MCP.** Checked over JSON-RPC (`scratch/t/p/mcpcheck.py`):
- **initialize:** `protocolVersion` is the client's when supported (2025-06-18). An unknown version gets the
  server's latest, 2025-11-25. Capabilities are tools and resources with `listChanged: false`; `serverInfo` and
  `instructions` are included.
- **tools/list:** 39 tools. Every `inputSchema` is a well-formed JSON Schema object (types, enum types, `required`
  ⊆ properties, `additionalProperties`). Names match `^[A-Za-z0-9_.-]{1,64}$`, and stay within 64 characters with
  Claude Code's `mcp__c11t__` prefix.
- **tools/call:** returns `content: [{type: "text"}]` and `isError`.
- **Errors:** an unknown tool is -32602; an unknown method is -32601; `prompts/list` is -32601 (not declared, which
  is correct); an unknown resource is -32002. Missing or bad arguments give `isError: true`.
- **Claude Code:** I registered it exactly as the guide says, `claude mcp add c11t -- env PYTHONPATH=…
  C11T_LIB=… python3 -m c11t.mcp`, in a throwaway `CLAUDE_CONFIG_DIR`. `claude mcp list` and `claude mcp get`
  report **✔ Connected**.

**Quick start, literally** (a copy of hashtable.cc as prog.cc, in a fresh directory):
1. The build line fails twice: `clang++` is not installed (it is clang++-21), and `-fpass-plugin=libCDSPass.so`
   without a path is not found by dlopen (m6).
2. `c11t.start('./prog', …)` then fails: "the socket path is too long (115 bytes)". The default directory is next to
   the program, and an agent's scratchpad is deep (m1).
3. With `dir=` added to `start` (not to `random`, which rejects it), it works. The bug is found exhaustively in 3
   executions; `p-bug.session` replays with "5 commands, 5 expects, 0 failed".

## Majors

### M1. The socket is open to whoever the umask and the directory's group allow; nothing checks the peer

**What happens.** Neither `session_server_start` (`bind`) nor `c11t.start` sets the socket's mode, and the server
never checks `SO_PEERCRED`. Connecting to a Unix socket needs only write permission on it, and the first client of
an idle session becomes its controller. A controller can:
- `save` or `record` to any path the victim can write (clobbering files);
- `replay` any path;
- `stop` the session.

The `.c11t/sessions` directory, NAME.json and the registry entries also follow the umask.

**Reproducer** (`scratch` session, `c11t.start(..., dir=D)`):
- **A setgid group directory** (`chgrp docker D; chmod 2775 D`), default umask 002: `srwxrwxr-x bdemsky docker
  sec1.sock`. Every member of `docker` can attach and control the session. Shared project directories in labs look
  exactly like this.
- **`os.umask(0)`** (containers, some CI): `srwxrwxrwx sec2.sock`, and the registry entry is `-rw-rw-rw-`. Any
  local user can attach. They can also rewrite the registry entry, which feeds M2's kill.

**Fix.**
- Bind under `umask(077)`, or `fchmod`/`chmod` the socket to 0600 before `listen`.
- Make `.c11t/sessions` and the registry directory 0700.
- In `accept_client`, reject any peer whose `SO_PEERCRED` uid is not `geteuid()`.

### M2. `c11t.sessions()`, `attach()`, `start()` and `stop_all()` signal an arbitrary process named in a stale entry

**What happens.** `_forget` runs for any entry whose socket is not alive. It sends SIGTERM to `meta['server_pid']`
with no check that the pid is still the server. (The SIGKILL to `pgid` does have the `_is_ours` basename check.)

Entries outlive their processes:
- a server killed by SIGKILL or the OOM killer leaves NAME.json (m4);
- `~/.cache/c11t` (the fallback registry) and `.c11t/sessions/` survive reboots.

After a reboot, pids are reused at once, so the next `c11t.sessions()` kills whatever got that pid. `_find` also
reads `./.c11t/sessions/NAME.json` relative to the cwd. In a shared directory such as /tmp, another user can plant
that file (see M1 for the permissions).

**Reproducer:**

    sleep 300 & SP=$!
    echo '{"name":"stale","program":"/x/ht","sock":"/nonexistent.sock","server_pid":'$SP',"pgid":'$SP'}' \
        > $C11T_HOME/registry/stale.json
    python3 -c 'import c11t; c11t.sessions()'
    # -> sleep is killed (wait status 143)

**Fix.**
- Verify the pid before signalling it: its `/proc/PID/exe` or cmdline is the program, and its start time (field 22
  of `/proc/PID/stat`, saved in the metadata) matches.
- Or signal nothing at all, and only unlink files.
- Only read metadata files owned by the user, and not group- or world-writable.

### M3. A path with whitespace, or a socket path naming an existing file, deletes the user's files

**The whitespace case.** `c11t.start` passes `--session-listen=SOCK` inside `C11TESTER`, whose options are split on
whitespace. So a program in a directory with a space (default `dir` = next to the program), or such a `dir=`, makes
the runtime listen on the path cut at the space. In `session_server_start`, if that path exists:
1. `bind` gets EADDRINUSE;
2. `connect` is refused;
3. the code calls it a stale socket and `unlinkat`s it, **whatever kind of file it is**.

When the session later ends, `remove_files()`/`session_ended()` unlink the cut path's `.json`, `.pid` and `.log` as
well. Meanwhile `start()` waits out its 60 s timeout and reports "did not start".

**Reproducer 1:**

    echo precious > /tmp/claude-1000/g26/sp; echo data > /tmp/claude-1000/g26/sp.json
    c11t.start('./crash', name='spc', dir='/tmp/claude-1000/g26/sp ace', timeout=5)
    # -> SessionError (timeout); /tmp/claude-1000/g26/sp and sp.json are gone

**Reproducer 2** (the C side alone; an agent's typo):

    echo secret > notes.txt
    C11TESTER='--session-listen=notes.txt' ./crash
    # -> notes.txt is now a socket; the file's contents are lost

**Fix.**
- In the stale branch, `lstat` the path and unlink only if `S_ISSOCK`; otherwise refuse.
- Derive `.json`/`.pid`/`.log` only when the path ends in `.sock`.
- In Python, refuse (or quote, if the option parser supports it) a socket path with whitespace.

### M4. MCP `program_random`/`program_conflicts` can block forever, and killing the MCP server orphans the run

**What happens.**
- `t_random` calls `c11t.program.run_random` with no timeout. The tool schema has no timeout argument either.
- A program whose thread spins without atomics (a common bug shape) or a large `runs` blocks the single-threaded
  MCP server indefinitely: it answers nothing, not even `ping`.
- When the client gives up and kills the server, the randomized execution process survives. It is in its own session
  (`start_new_session`) and keeps spinning at 100% CPU.

**Reproducer** (`scratch/t/p/mcphang.py`):
1. Call `tools/call program_random {program: crash, args: ["6"], runs: 10}`, then `ping`.
2. No reply arrives within 20 s.
3. Kill the MCP server: `crash 6` is left running with ppid 1, state R. I killed it by pid.

**Fix.**
- Give program tools a default time bound: `timeout` in the schema, default 60–120 s. `random(timeout=)` already
  returns partial results.
- Kill the process group on any exception or exit, and on SIGTERM to the MCP server (atexit plus a signal handler).
- Better still, run program tools in a session-like job, so that the tool returns `{"job": …}`.

### M5. The idle timeout kills a running job that no client is waiting for

**What happens.** In `serve_loop`, `lastActive` advances only on a client line or while a client waits for a job. A
job started with `async` (or by a script that then hit its timeout and exited) runs with no client waiting. After
`--session-idle` seconds, `shutdown_session` SIGKILLs the session's process group mid-job. The result is lost, and
so is the session.

The guide's Pitfalls does mention this ("a running job with them"). But design §11.1 says "a disconnect never ends
the session or a running explore … a script timeout never loses work". The guide's own Jobs bullet says "Every
command runs in the server as a job; a disconnect never ends it". The MCP default flow (`wait` 60 s, then
`{"job":N,"status":"running"}`) invites exactly this pattern. Also, `c11t.sessions()` (or anything that connects)
resets every session's idle clock, so whether a job survives depends on unrelated polling.

**Reproducer:**

    s = c11t.start('./ht', name='idl', idle=5, dir=D)
    s.cmd('async randomized execution 20000')        # about 36 s
    s.detach(); time.sleep(12)
    c11t.attach('idl')               # -> NoSession; the job and its result are gone

**Fix** (one line): in `serve_loop`, `if (running) lastActive = t;`. Idle then means no job and no command. Keep
`stop` for runaway jobs. Do not let `_alive()` and `sessions()` connections count as activity.

## Minors (one line each)

- **m1 (usability; high impact for agents).** The default session directory is next to the program, so any program
  under a deep path (Claude Code's scratchpad, 100+ bytes) fails `start` with "socket path too long". persist.py
  fails 7 of 7 with TMPDIR in the scratchpad. Fall back to a short directory automatically
  (`$XDG_RUNTIME_DIR/c11t/s/NAME.sock`, or a symlink).
- **m2.** Two concurrent `c11t.start(name='dup')`: both return a "control" Session on one session. Repeated runs
  show: (a) the loser attached to the winner's session with the winner's seed (asked for 0x2, got 0x1); (b) one of
  the two is silently read-only at its next command; (c) the metadata's `pgid` is the losing launcher's pid. Fix:
  after attaching, check that `hello['pid']` is the pid it launched; else raise "name in use".
- **m3.** `Session.stop()` (the guide's quick start ends with `s.stop()`) and any self-ended session (crash, idle,
  quit) leave the registry entry. It is only cleaned lazily by the next `sessions()`/`_find`. Have `Session.stop()`
  call `_forget`.
- **m4.** `_forget` never removes `NAME.log`, so the logs of crashed or server-killed sessions pile up in
  `.c11t/sessions`.
- **m5.** `shutdown_session`: when the engine dies on its own just before `stop` (the quit "succeeds" because EOF
  follows), `remove_engine_dir()` is skipped and `/tmp/c11tester-session-*` leaks (7 of 8 trials). Always call it
  once the engine is gone.
- **m6.** A failed `--session-listen` start ("a session is running …", "cannot listen …") leaks an empty
  `/tmp/c11tester-session-XXXXXX`: 17 from my same-name races, and 2 from a direct reproducer.
- **m7 (guide).** The build line names `clang++` (the plugin needs clang 21: `clang++-21`) and a bare
  `-fpass-plugin=libCDSPass.so` (dlopen does not search the cwd), and never says where the plugin is. Write
  `<plugin dir>/libCDSPass.so` and the LLVM version.
- **m8 (guide).** It says the Session methods are "generated from the schema"; they are hand-written and checked by
  describe-sync.py. Say so.
- **m9.** The `wait`/`job`/hello `last_job` default is the latest job *any* client started. A read-only observer's
  `state` after the controller's job makes `wait` (no N) return the observer's reply. Default to this client's
  latest, or the latest non-observe job.
- **m10.** Observers' commands are jobs in the same 64-slot ring, so they (and any 64 later commands) can evict an
  unread controller reply. Pin unread replies, or keep observes out of the ring.
- **m11.** A blank or `#` line gets no reply (in the server, as in the engine), so `s.cmd('')` hangs forever. Reply
  with an error, or reject the line in Python.
- **m12.** The server is single-threaded and uses `SO_SNDTIMEO` 10 s: one client that does not read its replies
  stalls every client for 10 s per reply.
- **m13.** `accept_client` treats `POLLRDHUP` (a half-close) as "the controller is gone". A client that sends and
  then `shutdown(SHUT_WR)` (`nc -N`) is dropped, and its reply is never delivered.
- **m14.** A server SIGKILLed while a job runs leaves the engine running that job to completion. For a spinning
  program, that is forever, with no idle timeout. Only a later `sessions()`/`attach`/`start` kills it.
- **m15.** MCP: the `wait` tool's schema says `timeout` default 0 = "wait until it is done", but the server maps 0
  to 60 s.
- **m16.** MCP: tool descriptions list the cursor fields twice ("state, step, ended, outcome, bug, …, state, step,
  ended, outcome, bug"), and leak describe's internal kinds into every argument ("(pos; int)", "(key; thread)").
- **m17.** MCP: `notifications/cancelled` is ignored, and nothing else is read during a call (single-threaded): a
  cancelled 60 s `wait`/`explore` still blocks the server for 60 s.
- **m18.** Packaging: pyproject ships no `schema.json` (no package-data) and points `readme` outside the project.
  The MCP resources resolve `../../doc` from the package. A `pip install` therefore breaks `c11t.schema`, and the
  guide and session resources fail too. PYTHONPATH use (the documented way) works.
- **m19.** `Bug.explain()` and `outcomes` print script paths inside `/tmp/c11tester-session-*`, which `stop`
  deletes. Say so, or copy the bug's script next to the saved session in `save_regression`.
- **m20.** `c11t.stop_all()` (recommended in the quick start) stops every session in the per-user registry,
  including another agent's on the same account. Scope it to `dir=`/a prefix, or warn.
- **m21.** `NAME.json`/`NAME.log` are world-readable under umask 002 (program output, args, cwd).

## Constraints (not bugs; worth knowing)

- **A program that `_exit`s or is SIGKILLed in an execution aborts the whole session.** This predates E2 (c6166a4's
  one-shot session does the same). The persistent server now reports it cleanly and keeps the log.
- **A window or randomized execution job on a thread that spins without atomics never ends.** Only `stop` ends it.
- **The registry lives in `$XDG_RUNTIME_DIR` by default, which systemd removes at logout.** Sessions then go on
  (until idle) but cannot be found by name; attach by socket path still works.
- **`--session-idle` counts only client activity.** See M5 for the fix I recommend.

## LLM-usability critique

**Package.**
- **Strengths.**
  - The surface is good: a method per command, dict replies, `JobTimeout` carrying the job, and `NoSession` with
    the live sessions in its hint.
  - `help(c11t)` is a real entry point.
  - Errors carry hints ("pass take=true", "dir='/tmp/somewhere-short'").
  - `run_suggestion` turns suggest's output into a Window in one call, which saves an agent several round trips.
- **The first-run experience breaks on the most common agent setup.** Deep cwd: m1. Spaces in paths: M3. An agent
  will hit these before anything else.
- **`strict=False` by default returns `{"ok": false}` dicts that agents forget to check.** I would make
  `strict=True` the default for persistent sessions, with `SessionError.reply` holding the dict.
- **`s.run_random()` returns a dict but `w.explore()` a Result.** Fine, but `Result.bugs` vs the randomized execution reply's `groups`
  means two ways to find bugs. A uniform `.bugs` on randomized execution replies would help.
- **`c11t.run_random` and `start` take different keyword sets** (`dir=` only on `start`). An agent that copies one into
  the other gets a TypeError.

**MCP tools.**
- **The set is complete, but large.** 39 tools are about 6.8k tokens of tool definitions.
- **Several tools are rarely useful to an MCP agent:** `help` duplicates `describe`; `record`, `replay` and `expect`
  are for regression files; `control` is only needed with `take`. Fold them into `command`, or into one
  `session_admin` tool.
- **Point/thread syntax is not in any tool schema.** The `hold` `at` argument says "POINT". An MCP-only agent must
  read the `c11t://guide` resource, and Claude Code shows resources only on request. Put a 2-line grammar (`at=F:L`,
  `enter=F`, `return=F`, `in=F`; threads by name, e.g. `worker#1`) into the instructions string, or into the
  hold/run_until/window descriptions.
- **The `wait`-then-poll flow is right, but see M5:** an agent that walks away from a running job can lose it.

**Guide (doc/agent-guide.md).**
- **It works as a single entry point.** The workflow, recipes, persistent sessions, MCP setup and pitfalls are all
  there. The quick start reproduces the documented result once m7 and m1 are worked around.
- **What is wrong or missing:**
  - the build line (m7);
  - "generated" (m8);
  - "a disconnect never ends it" vs the idle pitfall (M5);
  - "removes … the log" (kept on a crash);
  - no mention that one session runs one job, so parallel exploration needs `c11t.pool` with separate named
    sessions (it is under Pitfalls only);
  - no word on where libCDSPass.so and libmodel.so live in this tree.
- **Stale:** "trace, explain (the causal slice) and diff … come with agent API E1". Fine if E1 is next, but it
  reads as a TODO in a newcomer's entry point. Say "not yet available".
