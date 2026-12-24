# US-058 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-058-python-code-page.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-058-python-code-page@c42aecb`

## Plan

- [x] 1. `tests/run.sh` case `python_streams_code_page`
  - [x] 1.1 List the `.py` entry points the manifest heredoc and `SCOUT_FILES` ship; one
    the case has no payload for fails it, with a hint to add one (D2)
  - [x] 1.2 `scripts/scout-enrich.py`: a hit in `src/déjà/holder.py` (made at run time in
    the fixture copy), run directly with `PYTHONUTF8=0`, `PYTHONIOENCODING` unset,
    `LANG=C`, `LC_ALL`/`LC_CTYPE` unset (D1); expect the definition with the path
    escaped as `src/d\u00e9j\u00e0/holder.py:2-3 Holder/target <- 2`
- [x] 2. Prove it: the byte read turned back into `sys.stdin.read()` fails the case on
  Windows; restored it passes
- [x] 3. TEST_MATRIX row

## Acceptance Criteria

- [x] AC1 case runs each shipped Python entry point directly on a non-ASCII path payload
- [x] AC2 a text read fails the case on Windows; Linux result from CI recorded
- [x] AC3 no `PYTHONUTF8=1` in `scripts/scout-hook.sh`
- [x] AC4 quick green; matrix; backlog archive and ROADMAP tick in the `done` commit

## Validation

- [x] `TESTS_ONLY="python_streams_code_page" bash tests/run.sh`
- [x] `bash scripts/validate.sh quick`

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — Stream environment of the case  (status: ratified)
- Planned: AC1 runs the script with `PYTHONUTF8` and `PYTHONIOENCODING` unset and `LC_ALL=C`.
- Actual / proposed: `PYTHONUTF8=0`, `PYTHONIOENCODING` unset, `LANG=C` with `LC_ALL` and `LC_CTYPE` unset.
- Crosses invariant: the AC1 proof method.
- Why: from Python 3.15 UTF-8 mode is on by default (PEP 686), so an unset `PYTHONUTF8`
  would stop proving anything on Windows; `PYTHONUTF8=0` keeps the code page. With
  `LC_ALL=C` and `PYTHONUTF8=0`, PEP 538 skips locale coercion (it never runs while
  `LC_ALL` is set), so Python's own file-system encoding becomes ASCII and `open()` on
  the non-ASCII path fails for a reason no real hook run has. `LANG=C` is the real
  "C locale" case: Python coerces it to C.UTF-8.
- Resolution: ratified by the agent under the human's delegation of 2026-12-24 23:23
  ("decide the choices in this session yourself").

### D2 — A new entry point is not covered silently  (status: ratified)
- Planned: AC1 says the case finds entry points from the manifest and `SCOUT_FILES`,
  "so a new one is covered without editing the case".
- Actual / proposed: the case finds them that way, but each needs a payload only its
  author can write, so an entry point the case has no payload for fails the case with
  a hint to add one.
- Crosses invariant: the AC1 proof method.
- Why: a generic run of an unknown script cannot know what input it takes or what
  output proves its streams are right.
- Resolution: ratified by the agent under the same delegation.

## Notes

- 2026-12-25: todo → in_progress. US-057 (Blocked By) is done on main at c42aecb.
  A prototype outside the repo on Windows (Python 3.12.1, stdin cp1252): the byte read
  prints the definition with `src/d\u00e9j\u00e0/holder.py`; the text read prints `{}`
  (the hit is dropped silently, no traceback).
- 2026-12-25: case passes; it fails on a text read of stdin and on an unknown `.py` entry point (both shown, files restored). quick on `899542e` green (146/146, 7m24.1s). in_progress → human_review; supervise next.

- 2026-12-25: supervise (fresh subagent, c42aecb..ed248e9): Declared Files, D1/D2 honest and ratified, rerun 1/1 and quick 146/146, AC2 Windows half and D2 shown in a scratch copy, D1 confirmed on WSL Python 3.13.5 (`LC_ALL=C PYTHONUTF8=0` gives an ASCII fs encoding; `LANG=C` is coerced to UTF-8), no non-ASCII path committed, the case runs on Linux CI. Decisions: the Linux result comes from CI after the push (planned); on Linux the case is no guard, since coercion makes a text read pass there too (the bug is Windows-only, as the packet expects); the CI `n/a: scout_` grep does not cover this case, filed as a backlog item in the `done` commit; the write half is guarded, because `ensure_ascii=False` would put raw cp1252 bytes on stdout on Windows and the `\u00e9` assertion would fail.
- 2026-12-25: approved for merging under the human's delegation of 2026-12-24 23:23. human_review → merging.
- 2026-12-25: pushed c42aecb..fdc061e; CI run 51641802515 green. merging → done.

## Confusions
