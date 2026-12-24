# US-048 Workpad

<!-- This is the live execution log for the story. Mutate freely.
     Do not store contract material here — that belongs in US-048-scout-skill-measure.md. -->

**Environment:** `DESKTOP-61EFMQJ:F:/Projects/harness-scaffold.worktrees/US-048-scout-skill-measure@549fa53`

## Plan

- [x] 1. Setup
  - [x] 1.1 Pin the pack on this machine's Python 3.12 (2.2.0, tree-sitter 0.27.0) and download its grammars; `--status` reads `active`
  - [x] 1.2 Clone DienChan into the session scratchpad (`core.autocrlf=false`), remove its `origin`, install with `--update --with-scout --yes`
  - [x] 1.3 Pilot: a real `claude -p` grep in the clone gets "scout-enrich automatically added 5 symbol definitions"
- [x] 2. Key and rule: `US-048-artifacts/questions.md`, derived with `ast`, checked with `git grep -w`
- [x] 3. Runner and tally: `run.sh`, `tally.py`; tally checked on a real pilot stream counted by hand (pilot 2)
- [x] 4. Commit 2 and 3 before the first run (`0631b6e`)
- [x] 5. 16 runs: Q1-A-1 alone, then 15 interleaved A/B
- [x] 6. Grade, table in `results.md`, verdict by the committed rule: B helps (lines 20 → 0)
- [x] 7. ROADMAP, backlog, TEST_MATRIX; quick rung
- [x] 8. Supervise (fresh subagent, no defects), then human_review

## Acceptance Criteria

- [x] AC1 throwaway clone with the hook active, real DienChan untouched
- [x] AC2 four questions with a key committed before any run
- [x] AC3 16 runs, same model and tools
- [x] AC4 per-run numbers and summaries committed
- [x] AC5 verdict by the rule written before the runs
- [x] AC6 ROADMAP and backlog record verdict and numbers

## Validation

- [x] `python tally.py pilot2.jsonl` — 1 Read of `offset 289 limit 11` counted as 11 lines, 1 grep, 1 enrichment notice
- [x] `bash scripts/validate.sh quick` — passed, all 133 cases (the `scout_enrich_*` cases run now that the pack is installed); 544 s on a loaded machine
- [x] `shellcheck docs/stories/US-048-artifacts/run.sh` (0.12.0) — clean

## Deviations

None.

## Notes

- 2026-12-23: `main` local was 14 behind `origin`; another session had already landed
  US-046 and US-047. A worktree opened for US-046 by mistake was removed before any
  commit.
- 2026-12-23: Human approved the measurement, the pack install on this machine's
  Python and the cost (about 2–8 USD) in chat ("duet").
- 2026-12-23: Isolation. Pilot 1 with user settings loaded cached about 30k tokens of
  user-level SessionStart hooks (output style, superpowers, context-mode). Runs use
  `--setting-sources project,local --strict-mcp-config --disable-slash-commands
  --tools Read Grep Glob Bash`, so the project's scout hook is the only hook and the
  numbers measure the search, not this machine's setup. Pilot 2: no SessionStart
  hook fired, the scout hook did.
- 2026-12-23: Model `sonnet` for every run (a typical search-subagent model, and the
  cost cap); Bash allows only `grep` and `rg`, in both conditions.
- 2026-12-23: The hook enriches only hits with line numbers (`file:line:`), so the
  condition B text tells the agent to search with `-n` / output_mode content. That is
  part of what the skill would say, so it is measured, not controlled away.
- 2026-12-23: `validate.sh quick` on `main` `fec2e8b` before the pack install: passed
  with 9 skipped checks (the `scout_enrich_*` cases, pack missing).
- 2026-12-23: First run printed a `UnicodeEncodeError` in `tally.py` (Windows stdout is
  cp1252); the run's stream was complete. Fixed with `sys.stdout.reconfigure`, re-tallied,
  no rerun.
- 2026-12-23: Grading. A regex check flagged Q4-B as 4/5 callers; reading the answers
  showed `Registration.\_\_init\_\_` escaped in Markdown, so both are right. Every
  other non-key name in an answer was a variable or a note, not a claimed caller
  (Q3-A named `placements_from_records` and others only to say they are not callers).
- 2026-12-23: The answers are not committed: `harness-scaffold` is PUBLIC and DienChan
  is PRIVATE. `questions.md` does name four DienChan functions and files; scripts/face3d
  paths were already public in the backlog and an older workpad. Raised to the human
  before push.
- 2026-12-23: Cost of the whole measurement with pilots: about 0.68 USD.
- 2026-12-23: Supervise (fresh subagent): no defect. It re-ran `tally.py` on all 16
  streams (every field matches), re-derived the key with its own `ast` walk, regraded
  all 16 answers (all right), captured a real hook payload in the clone, reran the quick
  rung (133 passed). Corrections taken: pilot 2 is a real stream counted by hand, not a
  hand-made one; and the isolation note above is only partly true, since the user-level
  `CLAUDE.md` still loaded (Vietnamese answers, one GitNexus `ls` in Q3-A-1), equally in
  both conditions. Raised to the human: the verdict rests on one 20-line Read; B also
  differs from A by "search with -n" and the answer form; DienChan names in a public repo.
- 2026-12-24: Human approved in chat ("duyet") after the review summary, which
  recommended: accept the verdict and write a short skill in a later story (mostly
  "search with line numbers" and the answer form), and push `questions.md` as it is.
  Taken as approval of those recommendations and of the push. Status → merging.
- 2026-12-24: Push gate red once: `scout_enrich_degrades` exit 141 with `{}` on stdout.
  Root cause in `tests/run.sh`, not in this story: the no-op paths exit without
  reading stdin, a late `sed` payload writer gets SIGPIPE and `pipefail` reports it.
  Fixed on `main` as tiny work (`0c86ca3`, made in a separate clone because another
  session was committing in the main working tree); story rebased onto it.
- 2026-12-24: Pushed `0c86ca3..e53b928` (gate 133/133 after the rebase). Status → done.
