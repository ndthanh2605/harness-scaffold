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
- [x] 3. Runner and tally: `run.sh`, `tally.py`; tally checked on a hand-made stream (pilot 2)
- [ ] 4. Commit 2 and 3 before the first run
- [ ] 5. 16 runs, interleaved A/B
- [ ] 6. Grade, table in `results.md`, verdict by the committed rule
- [ ] 7. ROADMAP, backlog, TEST_MATRIX; quick rung; supervise

## Acceptance Criteria

- [ ] AC1 throwaway clone with the hook active, real DienChan untouched
- [ ] AC2 four questions with a key committed before any run
- [ ] AC3 16 runs, same model and tools
- [ ] AC4 per-run numbers and summaries committed
- [ ] AC5 verdict by the rule written before the runs
- [ ] AC6 ROADMAP and backlog record verdict and numbers

## Validation

- [x] `python tally.py pilot2.jsonl` — 1 Read of `offset 289 limit 11` counted as 11 lines, 1 grep, 1 enrichment notice
- [ ] `bash scripts/validate.sh quick`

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
