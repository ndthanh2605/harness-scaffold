# US-052 Story Blocked By

## Status

in_progress

<!-- State machine and the gate for each transition: docs/HARNESS.md → ### State Machine.
     States: todo, in_progress, human_review, rework, merging, done, blocked. -->

## Lane

normal

## Product Contract

A story packet can list the stories that must land before it in an optional
`## Blocked By` section. `scripts/story-worktree.sh start` refuses to start the
story until each of them is `done` on the main branch. Backlog item "A Story
Cannot Say Which Stories Block It".

## Relevant Product Docs

- `docs/HARNESS_BACKLOG.md` → "A Story Cannot Say Which Stories Block It"
- `.claude/skills/harness-git-worktree/SKILL.md`

## Acceptance Criteria

- AC1: `start` exits 1 for a story whose `## Blocked By` names a story whose
  `## Status` on the main branch is not `done`. The message names every such
  blocker with its status and says how to fix it, and no worktree or branch is
  made. It starts once all are `done` on the remote main branch (`done` on the
  local main only is not enough). The check runs on every `start`, so a blocker
  added after the story started stops the next one.
- AC2: blocker IDs resolve as the script's own argument does (`US-007`,
  `E07-US-007`). An ID with no packet, or with several, is refused, naming the
  story, the ID and the fix. A high-risk story is read from its `execplan.md`,
  both as the blocked story and as the blocker.
- AC3: a line of the section that cannot be read is refused. Notes after the ID,
  `None`, continuation lines, HTML comments and fenced examples block nothing.
  Packets without the section, and packets from the templates as shipped, start
  as before.
- AC4: `docs/templates/story.md` and the high-risk `execplan.md` carry the
  optional section, the `harness-git-worktree` skill states the refusal, and
  every new message is printed by a `tests/run.sh` case.

## Design Notes

- Commands: `scripts/story-worktree.sh start <ID>`. `path` and `remove` do not
  read the section.
- Domain rules:
  - Both the packet and its blockers are read from the main branch, the same ref
    `start` branches from. A blocker is done when its `done` commit has landed.
  - A line of the section is one of: story IDs (bullet optional, several joined
    by `,`, `&`, `+`, `/`, `and` or spaces) followed by an optional note; `None`;
    or an indented continuation of the line above. Only the IDs that open a line
    count, so a note may name other stories.
  - Every other line is refused. A blocker written in a form the script does not
    know is then reported, not skipped.
  - The heading is matched without regard to case (`## Blocked by`).
  - An ambiguous ID (`US-103` in two epics) is refused even when one of the two
    is in the blocked story's own epic: the rule is the one `start <ID>` uses.
- Not done: `harness-check.sh` does not check that listed IDs exist. It would
  need a second copy of the section grammar and of the ID resolution, and `start`
  refuses an unknown ID before any work begins.

## Invariants & Flex

- `[INVARIANT]` Exit codes (0, 1, 2) and the behavior of `start` for a packet
  without the section stay as they are.
- `[INVARIANT]` The section is optional; packets without it stay valid.
- `[INVARIANT]` The check fails closed: a listed blocker that cannot be read or
  resolved refuses the start.
- `[FLEX]` How the section is parsed, function names, and message wording beyond
  the story, the blockers and the fix.

## Declared Files

```files
scripts/story-worktree.sh
scripts/README.md
docs/templates/story.md
docs/templates/high-risk-story/execplan.md
.claude/skills/harness-git-worktree/SKILL.md
tests/run.sh
docs/TEST_MATRIX.md
docs/ROADMAP.md
docs/HARNESS_BACKLOG.md
docs/HARNESS_BACKLOG_ARCHIVE.md
docs/GARDEN_LEDGER.md
docs/stories/US-052-story-blocked-by.md
docs/stories/US-052-story-blocked-by.workpad.md
```

## Validation

Choose proof that fits the kind of change: `docs/EVIDENCE.md`.

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/run.sh` cases for AC1–AC3, each red before the change; mutations of the new rules caught |
| Integration | `bash scripts/validate.sh quick` green with shellcheck on Git Bash, message trace clean |
| E2E | |
| Platform | Linux CI (`quick.yml`) green on the pushed range, after landing |
| Release | |
| Model/Property | |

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

A new optional packet section and a new refusal in `story-worktree.sh start`.
`--update` brings the templates, the script and the skill to a consumer; existing
packets need no change. A consumer packet that already has a `## Blocked By`
section written in another form is refused at `start` until its lines open with
story IDs.

## Workpad

Execution state lives in `docs/stories/US-052-story-blocked-by.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Add commands, reports, screenshots, or links after validation exists.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-052-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
