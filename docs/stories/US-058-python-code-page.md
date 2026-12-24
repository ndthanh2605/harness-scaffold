# US-058 Python Code Page

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Blocked By

- US-057 (same file: `tests/run.sh`)

## Product Contract

Every shipped Python entry point reads and writes its standard streams correctly
whatever the platform's text encoding: the Windows code page (cp1252) and a
non-UTF-8 POSIX locale (`LC_ALL=C`) alike. A `tests/run.sh` case feeds each one a
payload with a non-ASCII path, with `PYTHONUTF8` unset, and checks the output, so a
new script or a text-mode read fails the quick rung on the machine where it breaks.
The case runs on every platform, with no OS branch.

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "Python Scripts Use the Windows Code Page for
  Standard Streams"
- `docs/GARDEN_LEDGER.md` → `stdin-decoded-in-locale-codepage` (count 3)
- `docs/ROADMAP.md` → Phase 8

## Acceptance Criteria

- AC1: A `tests/run.sh` case runs each shipped Python entry point (today
  `scripts/scout-enrich.py`; the case finds them from the install manifest and
  `SCOUT_FILES`, so a new one is covered without editing the case) directly, not
  through `scout-hook.sh`, with `PYTHONUTF8` and `PYTHONIOENCODING` unset and
  `LC_ALL=C`, on a payload whose path holds non-ASCII characters, and asserts the
  path comes back intact in the output.
- AC2: Turning the script's byte read back into a text read (`sys.stdin.read()`)
  makes the case fail on Windows (Git Bash); restored, it passes. The Linux result
  of the same check is recorded in Evidence from the CI run.
- AC3: No `PYTHONUTF8=1` is added to `scripts/scout-hook.sh` (human decision
  2026-12-24: it would hide a regression on the hook path).
- AC4: `bash scripts/validate.sh quick` is green; `docs/TEST_MATRIX.md` has a row;
  the backlog item moves to the archive as done; `docs/ROADMAP.md` Phase 8 is ticked.

## Design Notes

- Use the existing `scout_run` helpers in `tests/run.sh` where they fit, but call the
  interpreter found the way `scout-hook.sh` finds it (`py` first on msys).
- Python 3.7+ coerces the C locale to UTF-8 (PEP 538/540), so the `LC_ALL=C` half may
  pass even with a text read on Linux; that is recorded, not worked around.

## Invariants & Flex

- `[INVARIANT]` No change to `scripts/scout-hook.sh`.
- `[INVARIANT]` `scripts/scout-enrich.py` changes only if the case finds a real
  encoding bug in it; then the fix is a deviation recorded in the workpad.
- `[FLEX]` Payload contents, case name, how entry points are listed.

## Declared Files

```files
docs/stories/US-058-python-code-page.md
docs/stories/US-058-python-code-page.workpad.md
tests/run.sh
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | AC1 case, shown failing on a reverted byte read and passing restored (AC2) |
| Integration | — |
| E2E | — |
| Platform | Windows (Git Bash) locally; Linux via the CI quick rung |
| Release | `bash scripts/validate.sh quick` green |
| Model/Property | — |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) — record in the
workpad `## Deviations`, do not silently work around — when any of these occur:

- A planned interface, signature, dependency, or data model does not work as
  specified and must change.
- The implementation needs a file not in `## Declared Files`.
- An acceptance criterion's proof method has to change.
- The only way to make something pass is a workaround, `TODO`/`FIXME`/`HACK`,
  or a suppressed warning / type error.
- An architecture constraint must be bent.

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-058-python-code-page.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-25, Windows (Git Bash), Python 3.12.1 (stdin code page cp1252).

- AC1: `case_python_streams_code_page` (`tests/run.sh`, `899542e`). It lists the `.py`
  sources of the manifest heredoc and `SCOUT_FILES` (today only
  `scripts/scout-enrich.py`), makes `src/déjà/holder.py` in the fixture copy, and runs
  the script directly, not through `scout-hook.sh`, with `PYTHONUTF8=0`,
  `PYTHONIOENCODING` unset, `LANG=C` and `LC_ALL`/`LC_CTYPE` unset (D1, ratified). It
  expects `src/d\u00e9j\u00e0/holder.py:2-3 Holder/target <- 2` and no traceback. With
  `scripts/other.py` added to the manifest the case fails with "scripts/other.py ships
  but no payload here checks its streams" (D2, ratified).
- AC2: with `json.loads(sys.stdin.buffer.read())` turned into
  `json.loads(sys.stdin.read())`, the case fails: "expected output containing
  'src/d\u00e9j\u00e0/holder.py:2-3 Holder/target <- 2', got: {}"; restored, it
  passes. The Linux result comes from the CI quick rung after the push (CI installs
  the tree-sitter pack, so the case runs there, not N/A); recorded below with the
  pushed range.
- AC3: `git diff origin/main -- scripts/` is empty: no `PYTHONUTF8=1` in
  `scripts/scout-hook.sh`, no change to `scripts/scout-enrich.py`.
- AC4: `bash scripts/validate.sh quick` on `899542e`: harness-check passed, 146/146
  cases, shellcheck clean, real 7m24.1s. Matrix row US-058 (`899542e`). The backlog
  archive and the ROADMAP tick go in the `done` commit, as in US-056 and US-057.
- Pushed: c42aecb..fdc061e to origin/main on 2026-12-25, after `validate.sh quick`
  (146/146) and `secret-scan`. AC2, Linux half: CI run 51641802515 is green with
  `python_streams_code_page` among the cases (the pack is installed there, and no
  `n/a` was printed for it); on Linux the case passes a text read too, because
  Python coerces `LANG=C` to C.UTF-8, so the guard is the Windows run.
  Backlog item archived, ROADMAP Phase 8 complete, ledger row
  `stdin-decoded-in-locale-codepage` promoted-test, in the `done` commit.
