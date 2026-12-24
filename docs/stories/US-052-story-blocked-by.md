# US-052 Story Blocked By

## Status

done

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
- AC3: only a heading line that is `## Blocked By` (any case; blanks or tabs
  between and after the words) opens the section. It fails closed: a line of it
  that cannot be read is refused; so is a packet that has that heading anywhere
  and leaves a fenced block or an HTML comment open; so is a packet in which no
  section is read but a line looks like the heading (indented, bold, with a
  colon or closing `#`s, or followed by a comment). Notes after the ID, `None`,
  continuation lines, closed HTML comments and closed fenced blocks, inside the
  section or not, block nothing. Packets without the section, and packets from
  the templates as shipped, start as before.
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
    by `,`, `;`, `&`, `+`, `/`, `and` or spaces) followed by an optional note; `None`;
    or an indented continuation of the line above. Only the IDs that open a line
    count, so a note may name other stories.
  - Every other line is refused. A blocker written in a form the script does not
    know is then reported, not skipped.
  - The heading is `## Blocked By` in any case, with any blanks or tabs between
    and after the words (`## Blocked by`, `##  Blocked By`). A longer heading
    (`## Blocked by upstream vendor`, `## Blocked By (optional)`) is another
    section, so a consumer's own headings are left alone.
  - A fenced block or an HTML comment is an example. One left open to the end
    of the packet would hide the lines after it, so it is refused when the
    packet has the heading anywhere, before it or after it. Without the heading
    it blocks nothing.
  - Fail closed on a heading that is not read: the raw packet (no fence or
    comment handling) is scanned for a line that looks like the heading, from
    one to three blanks of indent and any number of `#`, optional `**` around
    the words, then an optional `:` or closing `#`s and an optional `<!--`. If
    one exists and no section was read, `start` refuses, quoting the line. A
    longer heading (`## Blocked by upstream vendor`) does not look like it, so
    the story starts. A fenced or commented example of the heading in a packet
    with no real section is refused too; that is the price of failing closed.
  - Known gaps, rare, for a backlog follow-up: fence matching is simpler than
    CommonMark (any line opening with three backticks or `~~~`, at any indent,
    opens or closes a fence). A four-space-indented line of three backticks
    (code, not a fence, in CommonMark), a closing line with an info string, a
    longer fence that holds three backticks, or three backticks closed by `~~~`
    can pair up wrongly and hide lines of a section that is read, so a blocker
    there can be missed. A setext heading (`Blocked By` over `---`) is not read
    as the section, and the look-alike scan does not catch it.
  - The refusal of an unfinished blocker says to ask the human before removing
    it from the list, as the skill does.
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
story IDs. Sections under any other heading are not read.

## Workpad

Execution state lives in `docs/stories/US-052-story-blocked-by.workpad.md`.
`scripts/new-story.sh` creates it from `docs/templates/story.workpad.md` with
this packet; the agent fills it in at the `todo → in_progress` transition and
updates it throughout execution. Do not
embed execution state in this packet — keep the packet a stable contract.

## Evidence

Landed 2026-12-24:

- `bash scripts/validate.sh quick` passed on `5931a6d` (139/139 cases, Git Bash); the 24 `story_worktree_*` cases on WSL Debian with mawk 1.3.4: 22 passed, 2 not applicable there.
- Pushed `021f212..695b6e2`. Linux CI run 51586879375 failed: the shellcheck in CI flagged SC2030/SC2031 (`status_on_main` set `WANT` inside a subshell), which local shellcheck 0.12.0 does not flag; shellcheck 0.9.0 flags them too.
- Fixed in `26e5384`, pushed `695b6e2..26e5384`. Linux CI run 51587769705 is green.

Third rework from the third supervise (D3), on top of `7c3c39d` (the open-fence
hint):

- All 24 `story_worktree_*` cases by `TESTS_ONLY` → 24 of 24. New assertions in `story_worktree_blocked_by_format`: six look-alike headings, each exit 1 with "a line looks like that heading but is not read as one (" and "on its own line, outside any comment or fenced block" (after an open `<!--` earlier in the file, `## Blocked By ##`, ` ## Blocked By`, `## Blocked By <!-- note` closed on a later line, `## **Blocked By**`, `## Blocked By:`); `<!-- one per bullet` left open in the section (exit 1, "close the comment"); `- US-102; US-101` (blocked by both). `## Blocked by upstream vendor` still starts.
- Mutations of the D3 rules in `scripts/story-worktree.sh`, each checked applied and restored (`cmp` with a saved copy in a private scratch folder; `MSYS_NO_PATHCONV=1`), run against `story_worktree_start_blocked` and `story_worktree_blocked_by_format`, 9 of 9 caught: look-alike rule deleted; it refuses even when a section was read; no indent allowed; no `:`/`#` trailer; no `**`; no `<!--` trailer; `$` anchor dropped (fails the vendor heading); the open-comment `END` line deleted; `;` dropped from the separators.
- `shellcheck` 0.12.0 on both scripts: clean. `bash scripts/harness-check.sh`: passed.
- Not run: the full `validate.sh quick` (load limit on this machine; the orchestrator runs it at landing) and the Linux (WSL) cases, so the look-alike regex is not yet checked under mawk.

Second rework from the re-supervise (D2), `d27725c`, rebased onto local `main`
at `021f212`:

- All 24 `story_worktree_*` cases by `TESTS_ONLY`, before and after the rebase → 24 of 24. New assertions in `story_worktree_blocked_by_format`: a fence left open before the section (exit 1, names the open fence); a fence left open with no `## Blocked By` in the packet (exit 0); `##  Blocked By` and a tab-separated heading (exit 1, blocked by US-101).
- Mutations of the D2 rules in `scripts/story-worktree.sh`, each checked applied and restored (`cmp` with a saved copy; `MSYS_NO_PATHCONV=1` for `/` arguments), run against `story_worktree_start_blocked` and `story_worktree_blocked_by_format`, 6 of 6 caught: `inside = listed` → `inside = 1` (fails `fence left open, no ## Blocked By`); the raw-heading rule deleted, and `|| heading` dropped from `END` (each fails `fence left open before the section`); section heading back to one space (fails `##  Blocked By`); a literal space between `blocked` and `by` (fails `heading with tabs`); the `$` anchor dropped (fails `## Blocked by upstream vendor`).
- Blind cold start of `.claude/skills/harness-git-worktree/SKILL.md`: a fresh general-purpose agent on a `git archive HEAD` copy with the US-052 packet, workpad, backlog item, ROADMAP line and TEST_MATRIX row removed (grep for US-052 empty), asked what to do after `start US-105` is refused because US-101 is not done. PASS: "Do the blocker first. ... I would take US-101 through its own loop" and "If I thought US-105 does not really depend on US-101, I would not edit the list myself. I would ask the human first." It quoted the skill line "Do the blocker first, or ask the human before taking it off the list."
- `shellcheck` 0.12.0 on both scripts: clean. `bash scripts/harness-check.sh`: passed.
- Not run: the full `validate.sh quick` (load limit on this machine; the orchestrator runs it at landing on this head) and the Linux (WSL) cases.

First rework from the supervise pass (D1), `e1cf284` (`098db32` before the
second rebase):

- All 24 `story_worktree_*` cases by `TESTS_ONLY`, before and after the rebase → 24 of 24.
- Mutations of the reworked rules in `scripts/story-worktree.sh`, each checked applied and reverted (`cmp` with a saved copy), run against `story_worktree_start_blocked` and `story_worktree_blocked_by_format`, 4 of 4 caught: heading widened to `/^## blocked by/` (fails `## Blocked by upstream vendor`); `!listed &&` put back on the fence rule (fails `fenced block inside the section`); the `END` rule deleted (fails `fence left open`); the "Ask the human" sentence dropped (fails `removing a blocker needs the human`).
- `shellcheck` 0.12.0 on `scripts/story-worktree.sh` and `tests/run.sh`: clean. `bash scripts/harness-check.sh`: passed.
- Not run for the rework: the full `validate.sh quick` (a load limit after a kernel handle leak on this machine; the orchestrator runs it at landing on this head) and the Linux (WSL) cases.

Before the reworks, at `64d50c0` (`d6181a7` before the rebases):

- Red on the unchanged script: `TESTS_ONLY="story_worktree_start_blocked story_worktree_blocked_by_ids story_worktree_blocked_by_format" bash tests/run.sh` → 3 of 3 failed (`start US-105` exit 0 where 1 is expected).
- Green: the three cases, then all `story_worktree_*` with `new_story_paths`, `new_story_refusals` and `skills_call_scripts` → 27 of 27.
- Mutations on a throwaway clone, each checked applied, 10 of 10 caught: no call in `start`; no blocker ever open; only the first ID of a line read; unread line ignored; blocker status read from `HEAD`; HTML comments read; fenced blocks read; read failure ignored; heading case-sensitive; unresolvable blocker ignored.
- Linux (WSL, mawk 1.3.4, bash 5.2): 7 of 7 cases run there (the `start` cases, the three new ones included, and `story_worktree_rare_messages`).
- `TESTS_JOBS=4 bash scripts/validate.sh quick` with shellcheck 0.12.0 on Git Bash at `d6181a7`: harness-check clean, `shellcheck: shell gates clean`, 136 of 136 cases, message trace clean, `=== validate:quick passed ===` (2448 s, with other validation runs on the machine).
- `bash .harness/deviation-scan.example`: clean.
- Not covered: Linux CI on the pushed range (the branch is not pushed); a cold start of the changed skill text; the `harness-supervise` findings are fixed by the rework above.

Optional: when text cannot carry the proof (a visual or device check), keep the
files in a `US-052-artifacts/` folder next to this story and link them by
relative path. For a repo with a UI, copy `docs/templates/feature-map.md` to
`docs/product/features/` to record how to drive each feature.
