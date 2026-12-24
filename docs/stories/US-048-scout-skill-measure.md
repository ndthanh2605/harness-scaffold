# US-048 Scout Skill Measure

## Status

done

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

Before anyone writes `.claude/skills/harness-scout/SKILL.md`, numbers say whether its
text helps. In a repository installed with `--with-scout`, an agent answers the same
"where is X, what calls X" questions with and without the proposed skill text, and
the story records right answers, reads and tokens for both. The verdict is one of:
write the skill (a later story), or close the backlog item without one.

This is step 1 of `docs/ROADMAP.md` → 6e → `harness-scout` skill. Writing the skill is
not part of this story.

## Relevant Product Docs

- `docs/ROADMAP.md` → 6e
- `docs/HARNESS_BACKLOG.md` → "Scout Enrichment Has No Skill"
- `docs/ADOPTION.md` → "Optional: Scout Enrichment"

## Acceptance Criteria

- AC1: The run happens in a throwaway clone of `F:\Projects\DienChan` installed with
  `install-harness.sh --with-scout`, with `scripts/scout-enrich.py --status` reading
  active, and a captured hook payload showing an enclosing definition. The real
  DienChan repository is not written to.
- AC2: Four questions, each with an answer key written from the code before any run.
- AC3: Two conditions, A (hook, no skill text) and B (hook and the proposed skill
  text in the prompt), two runs per question per condition: 16 `claude -p` runs,
  same model and same tool allowance.
- AC4: Per run: right or wrong against the key, `Read` calls, lines read, search
  calls, input and output tokens, cost. The table and the per-run summaries are
  committed.
- AC5: The verdict follows a rule written before the runs: B "helps" when it is
  right at least as often as A and reads at least 25% fewer lines or costs at least
  25% less, over all 16 runs. Otherwise the item closes without a skill.
- AC6: `docs/ROADMAP.md` and the backlog item record the verdict and the numbers.

## Design Notes

- Runner: `US-048-artifacts/run.sh` drives `claude -p --output-format stream-json
  --verbose`, so each tool call and the final usage are counted from the stream, not
  estimated.
- Tools allowed: `Grep`, `Glob`, `Read`, `Bash(grep:*)`, `Bash(rg:*)`. No edits.
- The proposed skill text for condition B drafts the prompt part of step 2 in the
  roadmap: hits already name their enclosing definition, so read only that line
  range; return `file:start-end`, the symbol, one line on why, and what was not
  checked.
- The Python on this machine gets `tree-sitter-language-pack==2.2.0` and
  `tree-sitter==0.27.0` (the versions CI pins) and its grammars; approved by the
  human on 2026-12-23.

## Invariants & Flex

- `[INVARIANT]` The real DienChan repository is never written to.
- `[INVARIANT]` The answer key and the verdict rule are committed before the first run.
- `[INVARIANT]` 16 runs, A and B with the same model and tools.
- `[FLEX]` The four questions, the runner's wording, the table layout.

## Declared Files

```files
docs/stories/US-048-scout-skill-measure.md
docs/stories/US-048-scout-skill-measure.workpad.md
docs/stories/US-048-artifacts/README.md
docs/stories/US-048-artifacts/questions.md
docs/stories/US-048-artifacts/skill-text.md
docs/stories/US-048-artifacts/run.sh
docs/stories/US-048-artifacts/tally.py
docs/stories/US-048-artifacts/results.md
docs/stories/US-048-artifacts/runs/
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
| Unit | `tally.py` counts reads and lines correctly on one hand-checked stream |
| Integration | The hook is active in the clone: `--status` and one captured payload |
| E2E | 16 real `claude -p` runs, graded against the committed key |
| Platform | Windows (Git Bash) only; the measurement is not a gate |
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

Also stop if the runs would cost more than 10 USD in all.

## Harness Delta

None yet.

## Workpad

Execution state lives in `docs/stories/US-048-scout-skill-measure.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

2026-12-23, Windows (Git Bash), Claude Code 2.1.357, `claude-sonnet-5-6`.

- AC1: clone of DienChan `master` in the session scratchpad (`core.autocrlf=false`,
  `origin` removed), `install-harness.sh --update --with-scout --yes` ended "Scout hook:
  active"; a real `claude -p` grep there got "scout-enrich automatically added 5 symbol
  definitions". The real repository was only cloned from.
- AC2: `US-048-artifacts/questions.md`, committed in `0631b6e` before the first run.
- AC3: 16 runs by `US-048-artifacts/run.sh`, same flags for A and B.
- AC4: `US-048-artifacts/runs/*.json` and the table in `US-048-artifacts/results.md`.
  The answer text is left out: DienChan is private, this repository is public.
- AC5: all 16 right; lines read A 20, B 0; cost A 0.2698, B 0.2059 USD (−24%). By the
  rule, B helps. The hook alone already answered all 8 A runs, 7 of them without
  reading a file, so the absolute gain is small.
- AC6: `docs/ROADMAP.md` 6e step 1 and the backlog item "Scout Enrichment Has No
  Skill" carry the numbers; `docs/TEST_MATRIX.md` row US-048.
- `tally.py` on a real pilot stream checked by hand (one Read with `offset 289 limit 11`): 1 read,
  11 lines, 1 search, 1 enrichment notice.
- `bash scripts/validate.sh quick`: passed, all 133 cases, on the story branch.
- Pushed: 0c86ca3..e53b928 to origin/main on 2026-12-24. `0c86ca3` itself is the tiny
  `tests/run.sh` fix made for the push gate, landed just before.
