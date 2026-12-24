# US-055 Scout Skill

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

An agent in a project installed with this harness has a skill that tells it how to
find code cheaply: when to hand a "where is X, what calls X" search to an Explore
subagent instead of searching in the main session, the prompt to give that
subagent, and the form of its answer. When the scout hook (US-042, US-046) is
active, the prompt tells the subagent that each search hit already names its
enclosing definition, so it reads only that line range. When the hook is absent
or a grammar is missing, the same skill still works: it says to read around the
hit.

This is steps 2 and 3 of `docs/ROADMAP.md` → 6e → `harness-scout` skill. US-048
measured the prompt text first; by its rule the text helps (8/8 right in both
conditions, 20 → 0 lines read, cost −24%).

## Relevant Product Docs

- `docs/ROADMAP.md` → 6e
- `docs/HARNESS_BACKLOG.md` → "Scout Enrichment Has No Skill"
- `docs/stories/US-048-artifacts/skill-text.md` (the measured text) and `results.md`
- `docs/ADOPTION.md` → "Optional: Scout Enrichment"

## Acceptance Criteria

- AC1: `.claude/skills/harness-scout/SKILL.md` exists with `name` and `description`
  frontmatter. It says when to send a subagent to search and when not to; gives the
  subagent prompt (the question, where to look, how to use the `scout-enrich` block
  and read only the enclosing range); and the answer form (`file:start-end symbol —
  why it matters`, one per line, then a `Not checked:` line). The prompt's search
  guidance keeps the substance of the text measured in US-048.
- AC2: The skill says what to do when no `scout-enrich` block appears (hook not
  installed, grammar missing, hit without a line number): read a window around the
  hit, widen it if the definition is cut off, and do not read whole files by
  default.
- AC3: The skill ships in the main manifest of `scripts/install-harness.sh`, not
  only with `--with-scout`, because AC2 makes it work without the hook. A fresh
  install in `tests/run.sh` checks the file arrives; `harness-check` stays green.
- AC4: Two `claude -p` runs (Sonnet, same flags as US-048) in a throwaway clone of
  DienChan installed without the scout hook, with the skill's subagent prompt as the
  instruction, on two US-048 questions: both answers right against the US-048 key.
  Summaries committed without answer text (DienChan is private).
- AC5: The skill lists in `README.md` and `CLAUDE.md` name `harness-scout`;
  `docs/ADOPTION.md` → "Optional: Scout Enrichment" says the skill uses the hook
  when present; `docs/ROADMAP.md` 6e is ticked; the backlog item moves to the
  archive as done; `docs/TEST_MATRIX.md` has a row.

## Design Notes

- Base the prompt on `US-048-artifacts/skill-text.md`; add the dispatch rule and
  the fallback around it. Keep the skill short: the Growth Rule puts prose last,
  and the hook already does most of the work.
- When to dispatch: the answer needs searches across several files or reading
  more than a few ranges. Not for one known file or a single grep.
- AC4 reuses `US-048-artifacts/run.sh` and `tally.py` by path where they fit;
  any new runner lives in `US-055-artifacts/`.

## Invariants & Flex

- `[INVARIANT]` The skill is in the main manifest and works without the hook (AC2,
  AC3). If AC4 fails, stop: the skill then ships with `--with-scout` only, which is
  a deviation.
- `[INVARIANT]` The real DienChan repository is never written to.
- `[INVARIANT]` No change to `scripts/scout-enrich.py` or `scripts/scout-hook.sh`.
- `[FLEX]` The skill's wording, section order, and window size for the fallback.

## Declared Files

```files
docs/stories/US-055-scout-skill.md
docs/stories/US-055-scout-skill.workpad.md
docs/stories/US-055-artifacts/
.claude/skills/harness-scout/SKILL.md
scripts/install-harness.sh
tests/run.sh
README.md
CLAUDE.md
docs/ADOPTION.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/TEST_MATRIX.md
docs/GARDEN_LEDGER.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | — |
| Integration | Fresh install in `tests/run.sh` has `.claude/skills/harness-scout/SKILL.md`; `harness-check` green |
| E2E | AC4: two real `claude -p` runs without the hook, graded against the US-048 key |
| Platform | Windows (Git Bash); CI on Linux runs the quick rung |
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

Also stop if the AC4 runs would cost more than 2 USD in all.

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-055-scout-skill.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-24, Windows (Git Bash).

- AC1, AC2: `.claude/skills/harness-scout/SKILL.md` (`de3a952`). Its fenced prompt keeps
  the US-048 search text and adds the fallback: when no `scout-enrich` block names a
  definition, read about 20 lines each side of the hit and widen until the definition
  is whole.
- AC3: the line in the main manifest of `scripts/install-harness.sh` and a check in
  `install_fresh_and_idempotent` (`tests/run.sh`). With the manifest line removed the
  case fails with "harness-scout skill not installed"; restored it passes.
  `bash scripts/validate.sh quick` on `7ba5f50`: harness-check passed, 133/133 cases.
- AC4: `US-055-artifacts/run.sh` in a DienChan clone without the hook; Q2 7/7 and Q4
  6/6 right, every read a 12–42 line window, 0.28 USD in all;
  `US-055-artifacts/results.md` and `runs/`. The real DienChan was only cloned from.
- AC5: `README.md` and `CLAUDE.md` skill lists, `docs/ADOPTION.md` scout section,
  backlog item archived (the `scripts/` manifest check split off as a proposed item),
  `docs/TEST_MATRIX.md` row US-055. `docs/ROADMAP.md` 6e is ticked in the `done`
  commit: harness-check refuses the tick while the story is unfinished.
- Cold start (`docs/EVIDENCE.md`, "Docs or skills for agents"): a fresh agent with only
  the skill path, in a clone without the story files and without the hook, dispatched
  an Explore subagent with the skill's prompt and answered right; its two guesses
  became two sentences in the skill. `US-055-artifacts/cold-start.md`.
- Pushed: fd9f1e9..edce05d to origin/main on 2026-12-24, after `validate.sh quick` (139/139) and `secret-scan` on the rebased branch. `docs/ROADMAP.md` 6e ticked in the `done` commit (D1, ratified).
