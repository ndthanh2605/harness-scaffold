# US-060 One Helper for Pipes into the Program Under Test

## Status

human_review

## Lane

normal

## Blocked By

None

## Product Contract

A `tests/run.sh` case that feeds stdin to a harness program (a script under
`scripts/`, `.harness/` or a hook) gets that program's own exit status, never a
payload writer's SIGPIPE 141. Under `set -o pipefail`, `<writer> | <program>`
fails with 141 when the program exits without reading stdin and the writer is
still writing, which depends on load (ledger `pipefail-head-sigpipe`, count 2;
it made the US-048 push gate red once). Backlog: "A Pipe Under pipefail Reports
the Writer's SIGPIPE".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A Pipe Under pipefail Reports the Writer's SIGPIPE"
- `docs/GARDEN_LEDGER.md` → `pipefail-head-sigpipe`

## Acceptance Criteria

- AC1: `tests/run.sh` has one helper, `run_stdin <payload> <cmd...>`, that runs
  the command with the payload as its whole stdin and sets `OUT` (stdout),
  `ERR` (stderr), both without CR, and `RC`, the command's own exit status.
  It reads the payload from a file, so no writer process exists.
- AC2: every case or helper that fed a harness program through a pipe uses it:
  `scout_run`, `scout_run_json` and `case_python_streams_code_page`. No
  `set +o pipefail` workaround remains for this.
- AC3: `.harness/quick` (repo-local, not installed) fails, naming the lines,
  when `tests/run.sh` pipes into a path under `scripts/`, `.harness/` or
  `hooks/` (run directly, through `env`, or through an interpreter), and
  prints an `ok:` line otherwise. The grep has no hit on the new
  `tests/run.sh` and hits the three pipes on `main` before this story.

## Design Notes

- Commands: `run_stdin` writes `$WORK/stdin.$BASHPID` with `printf '%s'` (exact
  bytes, no added newline) and redirects it; per-process names avoid a
  `mktemp` process (US-054 process budget).
- Domain rules: the grep skips comment lines and `||`; `tee` and `sed` with a
  path argument are not matched, as the program token after `|` must be the
  path itself, `env ...`, or an interpreter (`"$var"`, bash, sh, python, py).

## Invariants & Flex

- `[INVARIANT]` `run_stdin` sets `OUT`, `ERR`, `RC` with the semantics of AC1;
  `scout_run`/`scout_run_json` keep their signatures.
- `[FLEX]` helper placement, temp file names, exact regex.

## Declared Files

```files
tests/run.sh
.harness/quick
docs/stories/US-060-pipe-helper.md
docs/stories/US-060-pipe-helper.workpad.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `TESTS_ONLY` on the `scout_enrich_*` cases and `python_streams_code_page`; the `.harness/quick` grep run against the new and the old `tests/run.sh` |
| Integration | `validate.sh quick` (deferred to the final orchestrator pass) |
| E2E | n/a |
| Platform | n/a |
| Release | n/a |
| Model/Property | n/a |

## Stop Conditions

Per `docs/templates/story.md`.

## Harness Delta

Ledger `pipefail-head-sigpipe` promoted to L0 (structure plus a quick-hook grep).

## Workpad

`docs/stories/US-060-pipe-helper.workpad.md`.

## Evidence

- Targeted run (before the speed-mode stop): `TESTS_ONLY="scout_enrich_real_payloads
  scout_enrich_languages scout_enrich_budget scout_enrich_kotlin_declarations
  scout_enrich_degrades scout_enrich_same_name scout_enrich_targets
  scout_enrich_absolute_paths scout_enrich_top_level scout_enrich_never_downloads
  python_streams_code_page" TESTS_JOBS=2 bash tests/run.sh` → all 11 passed.
- The quick-hook grep step, run alone: 0 hits on the new `tests/run.sh`,
  `ok:` and exit 0; on `main`'s `tests/run.sh` it names lines 4021, 4028, 4622
  and exits 1. shellcheck 0.12.0 clean on `.harness/quick` and `tests/run.sh`.
- Full `validate.sh quick` and `harness-check.sh`: deferred to the final
  orchestrator pass.
