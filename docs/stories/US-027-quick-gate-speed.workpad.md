# US-027 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-027-quick-gate-speed.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold@dd9b4fd`

## Plan

- [x] 1. Profile (AC1): subprocess count per `harness-check.sh` run, and
  setup-vs-check time split of the slowest `tests/run.sh` cases.
- [x] 2. Cut process creation at the hot spots the profile names (AC2).
- [x] 3. Prove unchanged behavior: full suite, one mutation per changed
  check, reread each mutated file (AC3).
- [x] 4. Fix the shellcheck `PATH` note in `docs/ROADMAP.md` (AC5).
- [x] 5. Time `validate.sh quick` with shellcheck on `PATH`; before/after
  table (AC4).
- [x] 6. TEST_MATRIX row; commit; supervise (fresh agent); human_review;
  push; Linux CI.

## Acceptance Criteria

- [x] AC1 profile recorded before optimizing
- [x] AC2 fewer process creations at profiled hot spots
- [x] AC3 all cases registered and green, mutations killed, messages and
  exit codes unchanged, Linux CI green
- [x] AC4 `real` ≤ 2m00s on Windows Git Bash with shellcheck on `PATH`
- [x] AC5 ROADMAP shellcheck `PATH` note works

## Validation

- [x] `time bash scripts/validate.sh quick` (shellcheck on `PATH`) — rung
  green, ≥ 41 cases, `real` ≤ 2m00s
- [x] `TESTS_ONLY=<case> bash tests/run.sh` per changed check, green then red
  under mutation
- [x] `gh run watch <id> --exit-status` on `quick.yml` — Linux CI green

## Before / After

| Run | real | user | sys | cases | shellcheck |
| --- | --- | --- | --- | --- | --- |
| Before (2026-12-14, `dd9b4fd`) | 4m25.8s | 2m06.5s | 6m44.7s | 41 | skipped (not on `PATH`) |
| harness-check rewrite, run 1 (41 cases) | 1m47.9s | 0m46.8s | 2m41.2s | 41 | ran |
| + new case, run 1 | 2m00.4s | 0m49.8s | 2m44.8s | 42 | ran |
| + new case, run 2 | 1m47.5s | 0m49.1s | 2m47.6s | 42 | ran |
| `tests/run.sh` only, `TESTS_JOBS=4` | 105s | | | 42 | n/a |
| `tests/run.sh` only, `TESTS_JOBS=8` | 83s | | | 42 | n/a |
| After D1 (default `TESTS_JOBS=8`), run 1 | 1m24.6s | 0m55.4s | 3m12.0s | 42 | ran |
| After D1, run 2 | 1m25.7s | 0m55.5s | 3m10.9s | 42 | ran |

## Profile (AC1)

Method: a throwaway copy of `scripts/harness-check.sh` with an
`$EPOCHREALTIME` line before each `# ---` section (deleted after use), and
`$SECONDS` around single `TESTS_ONLY` cases. One process costs about 45 ms on
this machine (Windows 10, Git Bash, bash 5.2.37, 12 cores).

`harness-check.sh` on this repo (27 packets): 22.4 s in all.

| Section | Time | Processes |
| --- | --- | --- |
| Per-packet checks | 12.35 s | ~10 per packet: `grep` ×3–4, `awk` ×2–3 (`field_status` with `tr`), `$(story_id)`, `grep <<<` status regex, workpad `grep` |
| Closure claims (backlog, archive, ROADMAP) | 4.41 s | `grep -o \| sort -u` per claim |
| Install manifest drift and decision citations | 3.59 s | 2 per skill file (`grep -qxF < <(printf)`), 2 per manifest entry (`< <(grep)` per source) |
| Rule budget | 1.50 s | 3 per SKILL.md (`$(wc \| tr)`) |
| Rest | 0.4 s | |

Every `tests/run.sh` fixture drops the story packets, but each case still
pays the claims, manifest and budget sections (~10 s) per `harness-check`
call. After the rewrite, `harness-check.sh` takes 1.9 s on this repo.

Slowest cases after the rewrite (`TESTS_ONLY`, alone): `deviation_scan_epic_branch`
19 s (the four `deviation_scan_*` cases run `.harness/deviation-scan.example`,
not in Declared Files), `install_fresh_and_idempotent` 14 s
(`scripts/install-harness.sh`, not declared), `decision_citation` 7 s, most
others 1–4 s. Fixture copy is not a hot spot: the 135-file base copy takes
under 1 s and five `cp -R` of `docs/` together take about 1 s. So AC2's
"share one read-only fixture copy" is not applied: the profile does not
support it.

## Deviations

Every departure from the approved plan that crosses an `[INVARIANT]` (see
`docs/HARNESS.md` → `### Plan Deviation Protocol`). A crossing must not ship while
its entry is still `open` (not yet `ratified`). Leave this reading "None." when
empty.

### D1 — Raise the default `TESTS_JOBS` from 4 to 8  (status: ratified)
- Planned: the speed-up comes only from fewer process creations (Product
  Contract; `[FLEX]` "How processes are cut").
- Actual / proposed: after the `harness-check.sh` rewrite the rung runs
  1m47s–2m00s, so AC4 (≤ 2m00s) holds only some of the time. In
  `tests/run.sh` (declared), change the default of `TESTS_JOBS` from 4 to 8:
  the same 42 cases run, measured 105 s → 83 s for the suite alone. The
  remaining hot spots (`deviation-scan.example`, `install-harness.sh`) are
  not in Declared Files.
- Crosses invariant: the Product Contract's method (parallelism, not fewer
  processes). No case or check changes.
- Why: the rung must stay under 2m00s reliably, not on a good run.
- Resolution: ratified by the human in chat on 2026-12-14 ("duyet", option a). Alternatives were: (a) ratify D1; (b) declare
  `.harness/deviation-scan.example` and cut its processes (shipped hook,
  larger change); (c) accept 1m47s–2m00s and relax AC4.

<!-- Template for each entry — copy below "None." (and remove "None.") when one occurs:
### D1 — <short title>  (status: open | ratified)
- Planned: <what the plan said>
- Actual / proposed: <what was done or is proposed instead>
- Crosses invariant: <which [INVARIANT]>
- Why: <what forced it>
- Resolution: <ratified by whom / on what date, or what is needed to ratify>
-->

## Notes

- 2026-12-14: Intake: normal lane (Existing behavior, Cross-platform); story
  and the ≤ 2m00s target approved by the human in chat ("duyet").
- 2026-12-14: Synced main with origin/main. Result: clean. HEAD: dd9b4fd
- 2026-12-14: todo → in_progress.
- 2026-12-14: Rewrote the per-packet checks as one awk pass over all packets
  and workpads; claims, manifest membership, citation numbers and skill
  budget now use builtins or one process per section. Differential test,
  old vs new script on a copy seeded with 18 violations of every kind (empty
  file, empty and invalid status, CRLF, open fence, high-risk bundle,
  multi-ID claims, citations) under 3 budget settings: output identical byte
  for byte, same exit code. On this repo: identical output, 22.4 s → 1.9 s.
- 2026-12-14: Caught in review before running: splitting awk output on tab
  would let `read` merge an empty status field with its neighbour (tab is IFS
  whitespace); switched to `\037`.
- 2026-12-14: Seven rewritten rules had no case (no AC, no status value,
  invalid status, missing workpad, open fence, open deviation, skill budget
  warn), so their mutations would survive. Added
  `case_harness_check_packet_rules` (registered; 42 cases).
- 2026-12-14: Mutations M1–M15, one per rewritten check, run against the
  harness-check cases; each mutated file compared against the saved good
  copy (`cmp`) first: all 15 killed, file restored (`cmp` clean).
- 2026-12-14: AC5: the old note prepended `$LOCALAPPDATA/...`, a `C:\...`
  path whose `:` splits PATH in Git Bash. `cygpath -u` fixes it;
  `shellcheck --version` prints 0.12.0 and the rung prints
  `ok: shellcheck: shell gates clean`.
- 2026-12-14: D1 ratified; default `TESTS_JOBS` 4 → 8 in `tests/run.sh`
  (usage line and default). Rung twice: 1m24.6s and 1m25.7s, 42 cases,
  shellcheck ran.
- 2026-12-14: `harness-supervise` (fresh subagent) on `dd9b4fd..51e5361`:
  all 7 touched files declared; D1 ratified, no open entry; reran
  `validate.sh quick` (1m25.8s, 42 cases, shellcheck ran); own old-vs-new
  differential on 11 seeded violations under 3 budget settings identical;
  2 of the 15 mutations rerun independently, both killed, tree clean; no
  ledger defect. Pending by timing: Linux CI (after push) and packet
  `## Evidence` (at close).
- 2026-12-14: `in_progress → human_review`.
- 2026-12-14: Human approved `50b45c5`..`3dd0fe9` in chat ("ok");
  `human_review → merging`.
- 2026-12-14: Pushed dd9b4fd..b527281; Linux CI run 49237012129 green;
  `merging → done`.

## Confusions

<!-- only include when something was genuinely unclear during execution -->
