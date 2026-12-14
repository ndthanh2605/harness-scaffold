# US-029 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-029-seed-list-single-source.md. -->

**Environment:** `win32 Git Bash:F:/Projects/harness-scaffold@e433228`

## Plan

- [x] 1. `docs/ADOPTION.md`: replace the prose seed list with a `seeds`
  fenced block (AC1).
- [x] 2. `--help`, README diagram, README "Seeds, not copies." bullet:
  describe seeds by rule and point to ADOPTION.md (AC2).
- [x] 3. `scripts/harness-check.sh`: seed-list rule after the manifest drift
  check, same guard (AC3).
- [x] 4. `tests/run.sh`: new case, registered in `ALL_CASES` (AC4); mutation
  of the rule killed.
- [x] 5. `validate.sh quick` green with shellcheck; supervise; review.

## Acceptance Criteria

- [x] AC1 `seeds` block in ADOPTION.md equals the manifest seed targets
- [x] AC2 no other seed name lists; pointers to ADOPTION.md
- [x] AC3 harness-check fails on (a) missing, (b) extra, (c) no block; CRLF safe
- [x] AC4 new case registered and green
- [x] AC5 `install_*` cases unchanged and green

## Validation

- [x] `bash scripts/validate.sh quick` (shellcheck on `PATH`) — whole gate
- [x] `TESTS_ONLY=<new case> bash tests/run.sh` — AC3/AC4
- [x] mutation: rule's comparison disabled → new case fails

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

- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: e433228
- 2026-12-14: Intake: normal lane, 1 flag (Public contracts). Human chose
  "one list + rule". Found a fourth copy at README "Seeds, not copies."
  naming only 3 of 6 seeds (already drifted). todo → in_progress.
- 2026-12-14: Implemented. `docs/ADOPTION.md` holds the ```seeds block (6
  paths); `--help`, README diagram and README "Seeds, not copies." point to
  it. `harness-check.sh` rule sits inside the existing
  `[ -f scripts/install-harness.sh ]` block, reuses `manifest_entries`, and
  walks both lists in written order so messages are deterministic.
- 2026-12-14: New case `seed_list_matches_manifest` (registered after
  `manifest_skill_file_missing`): CRLF ADOPTION.md passes; (a) extra
  `src:dst` entry → "seeds block is missing 'docs/extra-seed.md'"; (b) extra
  block line → "seeds block names 'docs/not-a-seed.md'"; (c) fence renamed →
  "no ```seeds fenced block". Alone: 8.8s.
- 2026-12-14: Mutations, each applied (`cmp` differs) and restored (`cmp`):
  M1 doc set never filled → killed; M3 "extra path" viol replaced by `true`
  → killed; M2 CR strip removed from the new awk → survives on Git Bash
  because MSYS gawk already drops CR in text mode (`printf 'a\r\n' | awk
  '{print length($0)}'` → 1), killed under WSL Debian (same check → 2; case
  FAIL "no ```seeds fenced block"). Linux CI is the real proof of the CR
  strip.
- 2026-12-14: `bash scripts/validate.sh quick` with shellcheck: 45 cases,
  `=== validate:quick passed ===`, real 1m46.5s.
- 2026-12-14: `harness-supervise` (fresh subagent) over e433228..8ff27f0:
  no defect, no ledger row. All 8 touched files declared; Deviations "None.";
  seeds block equals manifest `src:dst` targets (diff, 6 paths); case rerun
  green; comparison mutation killed on Git Bash; CR-strip mutation killed on
  WSL Debian; full gate 45 cases, `=== validate:quick passed ===`, 1m51s.
  Open for the human: the `--help` text keeps one example seed
  ("such as docs/TEST_MATRIX.md"), an example rather than a list; minor
  notes (first block only, duplicate path not flagged) left as is.
  in_progress → human_review.
- 2026-12-14: Human approved in chat ("duyet"); the `--help` example seed
  stays. human_review → merging.
- 2026-12-14: Pushed e433228..bc78957; CI 49277112545 green. merging → done.
- 2026-12-14: Close-out found the packet and this workpad committed with CRLF
  (`git ls-files --eol`: the only 2 `i/crlf` files in the repo). Cause:
  edits made with Python `open(..., "w")` in text mode on Windows, which
  writes `\r\n`. Normalized to LF in the close-out commit; `harness-check`
  had passed on CRLF, so nothing caught it.
