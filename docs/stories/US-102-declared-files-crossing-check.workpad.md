# US-102 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-102-declared-files-crossing-check.md. -->

**Environment:** `local:F:/Projects/harness-scaffold.worktrees/us-102@d4d17cf` (branch `us-102-declared-files-check`)

HEAD: d4d17cf

## Plan

- [x] Packet and workpad (normal lane: an opt-in shipped hook, new failure only for undeclared crossings).
- [x] Case `deviation_scan_declared_files` in `tests/run.sh`, red at d4d17cf.
- [x] Check 3 in `.harness/deviation-scan.example` (one `git log`, one `awk`).
- [x] `docs/HARNESS.md` (Plan Deviation Protocol: exemption list, L1), `.harness/README.md`.
- [x] Backlog item Status `accepted (human, 2026-12-26)`; TEST_MATRIX row.

## Acceptance Criteria

- [x] AC1 undeclared crossing fails (commit, story, file named).
- [x] AC2 a `### D<n>` entry naming the file passes; a comment-only entry or a longer path (`scripts/c.sh.bak`) does not.
- [x] AC3 own packet/workpad, records files and a `dir/` folder line pass.
- [x] AC4 no-story-ID commits skipped and counted; a merge whose subject names the story is not read.
- [x] AC5 two-story commit (either declares: pass; neither: fail naming both); unknown story `note:`; CRLF packet/workpad.
- [x] AC6 every `deviation_scan_*` / `deviations_*` case still green.

## Validation

- [x] `TESTS_ONLY=deviation_scan_declared_files bash tests/run.sh` at d4d17cf (hook unchanged): FAIL, "expected exit 1, got 0" — red before.
- [x] `TESTS_ONLY="<all 25 deviation_scan_* and deviations_* cases> deviation_scan_declared_files story_id_shape_one" bash tests/run.sh`: 26 passed, 1 n/a.
- [x] shellcheck 0.12.0 on `.harness/deviation-scan.example` and `tests/run.sh`: clean.
- [x] `bash tests/script-conventions.sh`: ok.
- [x] `bash scripts/harness-check.sh`: passed, 103 packets, no violations.

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

None.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-26: Decided by the agent: the check lives in `.harness/deviation-scan` (it already has the story's commit range and runs in `quick` before a push; `harness-check.sh` reads one tree per commit and has no range), so it is opt-in L1 and this repository, which does not enable the hook, is not gated by it.
- 2026-12-26: Decided by the agent: every path of a story commit is checked, not only `SOURCE_RE`; packets and workpads come from the current tree (a deviation recorded later counts); `--no-merges --no-renames`; story IDs compare case-insensitively; a folder line ending in `/` covers files below it, no globs (none are used in packets); a deviation entry counts in any status (open entries on a done story are harness-check's job); an unknown or ambiguous story is a `note:`, not a failure.
- 2026-12-26: Sanity: `STORY_DIR=docs/stories/US-013-harness-script-tests DEVIATION_BASE=bf52742 bash .harness/deviation-scan.example` over bf52742..d4d17cf: 5 story commits checked, clean. From a984fcc~1: 13 checked, clean, since US-096/US-097 D1 names `scripts/harness-doctor.sh`; with that name blanked out of both workpads it fails on a984fcc as the backlog item describes. Full history (508 commits, 4.6 s): 345 checked, 162 skipped, 1 finding: 81862fe (US-014) changed `.gitignore`, undeclared, no deviation. An independent Python recount of the whole history agrees (2 crossings, one named by a deviation).

## Confusions

<!-- only include when something was genuinely unclear during execution -->
