# Harness Backlog

Use this file when an agent discovers a missing harness capability but should
not change the operating model immediately.

## Template

```md
## Missing Harness Capability

### Title

Short name.

### Discovered While

Task or story that exposed the gap.

### Current Pain

What was hard, repeated, ambiguous, or unsafe?

### Evidence

What observation proves this pain point is real, not a hunch (a reproduced
failure, a repeated transcript pattern, a specific friction moment — not "this
seems like it would help"). When moving to `implemented`, append what an
independent rerun (a fresh agent with no shared context, per this project's
own enforcement-tiers decision record, where tracked locally) confirmed the
fix actually worked.

### Suggested Improvement

What should be added or changed?

### Risk

Tiny, normal, or high-risk.

### Status

proposed | accepted | implemented | rejected
```

## Items

## Missing Harness Capability

### Title

Formal Merge-Approval Mechanism Doesn't Match Solo-Maintainer Reality

### Discovered While

US-002 and US-003 (2026-11-01) — both stories hit the same gap independently.

### Current Pain

`harness-git-land`'s step 1 requires a GitHub `APPROVED` PR review before
merging. In practice, review on this repo happens live in chat with the
agent, not via GitHub's review UI — there is no second human reviewer, and
the maintainer approves verbally ("ok, merge"). Both US-002 (which skipped
the PR step entirely, D1) and US-003 (which opened a PR but had no formal
GitHub review, D1) had to record a ratified deviation for the same reason.
Recording the same deviation every story is honest but repetitive, and the
skill contract increasingly describes a process that doesn't match how this
repo is actually used.

### Evidence

Two independent occurrences of the identical gap: `docs/stories/US-002-
tiered-enforcement-foundations.workpad.md` D1 (direct-to-main push, no PR)
and `docs/stories/US-003-harness-supervise.workpad.md` D1 (PR opened, no
formal GitHub review, chat approval instead). Same root cause both times,
confirmed by `gh pr view --json reviews` returning no approved review on a
PR the maintainer had already approved in chat.

### Suggested Improvement

Either (a) update `harness-git-land`'s step 1 to accept an explicit
"approved in chat" substitute — e.g. require the agent to quote the
maintainer's verbatim approval message in the workpad instead of a GitHub
review object, or (b) decide this repo's actual convention is direct-to-main
for a solo maintainer and formally retire the PR-based gate in
`harness-git-push`/`harness-git-land`. Either is a change to the documented
feature workflow (Harness Change Policy L3) and needs the maintainer's
explicit decision, not an agent's unilateral choice — this item only
proposes it.

### Risk

Normal — touches two existing skill contracts, no application code.
Testable by running a story through the chosen convention end-to-end.

### Status

implemented — resolved via `docs/decisions/0009-retire-pr-gate.md` and
US-006 (2026-11-01): the maintainer decided directly (option (b)) to retire
the PR-based gate rather than add a chat-approval substitute. State machine
gates, `harness-git-push`, and `harness-git-land` updated accordingly.

## Missing Harness Capability

### Title

Git Worktree Isolation Per Story (Autonomous Multi-Agent Support)

### Discovered While

Symphony execution layer design session — evaluating what Symphony's orchestrator
provides that the harness git skills do not cover.

### Current Pain

The git skills (commit, push, pull, land) assume the agent is already on the
correct branch in the correct working directory. There is no skill or protocol
for creating an isolated workspace per story before work begins. This means:

- Two agents working simultaneously on different stories would trample each
  other's working tree.
- Agents have no standard way to create and clean up a per-story branch.
- The harness cannot support autonomous task pickup (agent selects a `todo`
  story and starts work) without first solving workspace isolation.

### Evidence

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
the maintainer already runs 6 story worktrees there through Orca
(`e03-us008`, `e07-us002`, ...). Parallel worktrees that merge back to the
main branch can leave two packets `in_progress` at once, and the US-011
`deviation-scan` then exits 1 by design. The worktree design must say which
story a worktree owns, so the scan does not have to guess from status.

In-repo incident (2026-12-08): two agent sessions shared this repository's
working tree. Push `5d151d3..ab1fcdd`, made by the session recording the
audit, also carried `f6a9d40` and `aacbd95` from the US-012 session, before
US-012 was reviewed (`docs/stories/US-012-check-unshipped-decision-citations.md:137`).
The human then accepted pushing other sessions' commits (US-014 records the
range instead of blocking). The structural fix for unreviewed work leaving
early is still one worktree per session.

### Suggested Improvement

Add a `worktree.md` skill to `.claude/skills/` that:

1. Creates a `git worktree` for the story (`git worktree add ../US-XXX story/US-XXX`).
2. Is called at the `todo → in_progress` state transition, before the `pull` skill.
3. Records the worktree path in the story workpad Environment stamp.
4. Tears down the worktree at `done` (`git worktree remove`).

Update the story template state machine to reference this skill at the
`todo → in_progress` gate. Update the `pull` skill to pull into the worktree
rather than the main workspace.

This enables agents to autonomously pick well-planned isolated stories, work
in parallel without conflict, and commit independently — each story gets its
own working tree from the moment an agent claims it.

### Risk

Normal — touches story state machine and two existing skills, but no
application code. Testable by running two agents against different stories.

### Precondition (added by US-010)

Do not accept this item until the single-agent inner loop is measurably
clean. Parallel agents multiply whatever the inner loop produces, weeds
included ("don't automate a bad loop", Lauren Tan, *All Code Is Slop*).
Proposed bar: across the last 5 done stories, no reverted commit, and
`harness-supervise` found no undeclared file or unratified deviation;
the latest `harness-gardener` sweep promoted no new weed.

### Status

proposed

## Missing Harness Capability

### Title

Mechanical Plan-Deviation Enforcement via `harness-cli`

### Discovered While

Adopting the Plan Deviation Protocol (ADR-0005) from chronicler. chronicler
enforced it with a `scripts/validate-plan.sh` bash gate; that artifact is wrong
for this lineage (no product code to scan here, and the mature sibling harness
enforces through a Rust `harness-cli` + durable layer, not grep scripts).

### Current Pain

**Partially addressed by ADR-0006.** The structural half now runs mechanically in
`scripts/harness-check.sh` (no `open` deviation on a done story; `## Declared Files`
fences parse), and a language-agnostic source-marker gate ships as
`.harness/deviation-scan.example`. What remains for this item is a **durable**
record: bash gates are diff/branch-scoped and project-opt-in, with no queryable
history of deviations across stories. A `harness-cli` durable surface would close
that gap.

### Suggested Improvement

Once the scaffold gains a `harness-cli` (as in `repository-harness`), add a
mechanical deviation gate modeled on that surface:

1. A durable deviation/intervention record (cf. `harness-cli intervention add`)
   so deviations live in the durable layer, not only in workpad prose.
2. A `story verify` check that fails when the workpad `## Deviations` has an
   `open` (unratified) entry, when an added source file is absent from the
   story's `## Declared Files`, or when a workaround marker was introduced
   without a logged, ratified deviation.
3. Wire that check into whatever validation gate the state machine enforces at
   `in_progress → human_review` (the equivalent of chronicler's `validate:quick`
   chaining), so "done via an undocumented workaround" no longer passes.

### Risk

Normal — adds CLI behavior and a state-machine gate, but no product/application
code. Testable with seeded story packets (positive: ratified deviation passes;
negative: open deviation / undeclared file / unannotated workaround fails).

### Status

proposed

## Missing Harness Capability

### Title

Installer Manifest Is Stale Relative to Skills

### Discovered While

Adding the Plan Deviation Protocol (ADR-0005) and checking whether the change
seeds downstream projects via `scripts/install-harness.sh`.

### Current Pain

The installer copies a hardcoded file manifest. It still lists the pre-rename
skills `.claude/skills/{commit,land,pull,push}.md` — which have been deleted —
and omits the current `.claude/skills/harness-{intake,git-commit,git-push,
git-pull,git-land}/SKILL.md` skills entirely. So a freshly installed project
gets no git/intake skills (or stale references to deleted files), and the
deviation protocol's commit-skill self-check does not propagate. The manifest
must be hand-edited for every new doc/skill, which is how it drifted.

### Suggested Improvement

Update the manifest to the current skill layout (the `harness-*/SKILL.md`
directories), drop the deleted single-file skill entries, and consider deriving
the manifest from a glob or a tracked `MANIFEST` file so it cannot silently
drift from the repo contents again.

### Risk

Normal — touches only the installer script's file list, no application code.
Testable by running the installer into an empty target and diffing the result
against the scaffold's tracked files.

### Evidence

`scripts/harness-check.sh` now asserts manifest⇄filesystem parity in both
directions (US-002, 2026-11-01): it fails on a seeded skill file missing from
the manifest and on a seeded manifest entry pointing to a file that doesn't
exist, and passes on the real, in-sync repo state. Independently re-verified
by a fresh reviewer agent with no shared context (both fixtures reproduced
and confirmed, 2026-11-01) — satisfies Decision 0008's L2 gate.

**The root cause recurred for real, not just hypothetically (2026-11-01):**
testing `install-harness.sh` against an actual external project
(`F:\Projects\LeanGoes-Dict`) found `docs/decisions/0007`, `0008`, and `0009`
missing from the manifest — each added across US-002 through US-006 without
the manifest being updated, exactly the drift this item describes, just for
decision records instead of skills. `harness-check.sh`'s existing "decision
records referenced in HARNESS.md must exist" check did not catch this,
because it only checks the file exists in the *source* repo, not that it is
*in the manifest* — a target installed with the stale manifest failed
immediately on its own `harness-check.sh` run. Fixed as a tiny-lane patch
(three manifest lines), but the pattern has now recurred for two different
kinds of shipped files (skills, decisions) across six stories — strengthens
the case for deriving the manifest mechanically rather than hand-maintaining
it, per the still-open "Suggested Improvement" below.

### Status

partially implemented — the immediate breakage is fixed (2026-06-26, ratified
deviation during the validation-layer work): the stale `{commit,land,pull,push}.md`
entries are replaced with the current `harness-*/SKILL.md` skills, and the missing
decision records (0005, 0006) were added; installer now runs clean into an empty
target. The drift-detection gap is now closed (US-002, 2026-11-01):
`harness-check.sh` asserts manifest⇄filesystem parity in both directions, so a
future drift is caught mechanically instead of silently recurring. **Still
open:** deriving the manifest from a glob / tracked MANIFEST file is not
done — the heredoc list in `scripts/install-harness.sh` remains hand-maintained,
so the check detects drift after the fact rather than preventing it
structurally. That root-cause item stays open.

## Missing Harness Capability

### Title

Shipped Files Can Cite Decision Records the Installer Does Not Ship

### Discovered While

US-009 (`harden-harness-validation-and-adoption`), closing the downstream
report that an installed `harness-supervise` pointed at
`docs/decisions/0008-tiered-enforcement.md`, a file the installer deliberately
excludes.

### Current Pain

`install-harness.sh` ships `.claude/skills/**` and `docs/**` templates but no
numbered decision records, and `harness-check.sh` only verifies that a decision
path cited in `docs/HARNESS.md` exists in the *source* repo. Nothing checks the
reverse direction — that a *shipped* file does not cite a decision record the
installer omits — so a consumer gets a citation it cannot resolve. The class
recurred three times across US-006, US-007, and US-009, each found by a human or
a downstream install, never by a check.

### Suggested Improvement

Add a direction to `harness-check.sh`: for every path in the manifest (plus the
separately merged `CLAUDE.md`), fail if it cites `docs/decisions/<NNNN>-*.md`
or a bare `Decision <NNNN>` / `ADR-<NNNN>` name. Cheap, language-agnostic, and
it makes the invariant mechanical instead of convention. A shipped file that
genuinely needs to reference a decision record should cite the
`docs/HARNESS.md` section that states the operative rule instead.

### Risk

Normal — one added check in the L0 self-check. It can only go red on a real
dangling citation, but it will fail immediately on any pre-existing shipped file
that cites a decision path, so the first run may require fixing those first.

### Evidence

`grep -Hn 'docs/decisions/[0-9]'` over every manifest path plus `CLAUDE.md` at
`3eb597b` returns six shipped files: `harness-supervise`,
`principle-enforcement-tiers`, `harness-git-push`, `harness-git-land`,
`harness-intake/references/pstack-routing.md`, and `CLAUDE.md`'s managed-block
comment. A grep for bare `Decision <NNNN>` names adds
`harness-intake/SKILL.md` — so a path-only check would have missed a real
occurrence. After US-009 both greps return nothing, and an install into a temp
dir confirmed the installed tree carries no `docs/decisions/<NNNN>-*` reference
(verified 2026-11-28).

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
its own `docs/HARNESS_BACKLOG.md` logged this failure 3 times from the
consumer side: `harness-supervise` cites `docs/decisions/0008-tiered-enforcement.md`,
which does not exist there; `CLAUDE.md` cites "Decision 0009" for the PR-gate
retirement; and the same 0009 drift spread to `HARNESS.md:167` and both
git-land/git-push skills. US-009 fixed the scaffold side by hand. Nothing
stops the next shipped file from reintroducing it.

### Status

done (US-012)


## Missing Harness Capability

### Title

Detect Justification Comments in `deviation-scan`

### Discovered While

US-010 (harness-gardener), mapping Lauren Tan's *All Code Is Slop* talk onto
the harness.

### Current Pain

`.harness/deviation-scan.example` catches workaround *markers* (`TODO`,
`@ts-ignore`, ...). It misses a prose comment that defends a shortcut ("we
use setTimeout here because the panel mounts late"). The talk reports that
such comments led agents to copy roughly 200 timers across one app. A
comment that argues for a workaround spreads it further than an unexplained
workaround does.

### Evidence

Not yet observed in this repository (no application code). External
evidence only: the talk's Cursor timer incident. Re-evaluate after the first
`harness-gardener` sweep on a consumer repo with source; promote when the
ledger shows `justification-comment` at count >= 3.

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
a heuristic grep (`workaround|because|otherwise|on purpose|deliberately|must
not|kept for|...` in comments) over the 63 tracked source files finds 16
lines in 9 files. A sample read (`app/src/app.js:181`, `app/src/data.js:45`,
`scripts/android/drive.mjs:582`, `scripts/face3d/overlay_real_photos.py:1393`)
shows domain rationale, not defended workarounds. Count of real
`justification-comment` weeds: 0. Do not promote. The same sweep did find a
different recurring weed: `# noqa: E402` on 10 lines in 8 `scripts/` files,
each after a `sys.path.insert` sibling import. That is a structure fix in
the consumer (make `scripts/` a package, run with `python -m`), not a scan
rule here.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: add `TIMING_RE`
(`setTimeout\(|requestAnimationFrame\(|sleep\(`) and fail when an added
timing call sits within 3 lines of an added comment, unless a `DEVIATION:`
note is present. Failure message: "move the timing into the sanctioned
helper or record a DEVIATION; do not justify it in a comment".

### Risk

Normal (opt-in L1 hook, no change to L0).

### Status

proposed

## Missing Harness Capability

### Title

Check Failure Messages Must State the Fix

### Discovered While

US-010 (harness-gardener). The talk replaces reminders with 160+ lint rules
whose error text says how to fix the root cause.

### Current Pain

Some `harness-check.sh` messages name only the violation (for example
`missing '## Status'`). The agent then has to look up the fix in prose. That
puts a prose read back on the hot path a check was meant to remove.

### Evidence

`scripts/harness-check.sh` at US-010 time: the `check_packet` messages state
what is missing but not the action. The new rule-budget `warn:` lines do
state the action. No measured agent confusion yet.

### Suggested Improvement

Diff against `scripts/harness-check.sh`: append a short remedy to each
`viol` message (for example `missing '## Status' — add it from
docs/templates/story.md`). Diff against `.harness/README.md`: state the same
convention for project hooks.

### Risk

Tiny.

### Status

implemented — 2026-12-07, tiny lane (no story packet): every `viol` message
in `scripts/harness-check.sh` now ends with ` — <fix>`, `.harness/README.md`
states the convention for project hooks, and every shipped
`.harness/*.example` carries a `trap ... ERR` so no `set -e` exit is silent
(ledger `silent-exit-under-pipefail`). Proved in a temp clone: broken status
fixtures print the remedies; `deviation-scan` skip/violation paths are
unchanged; an injected `false` prints the trap line and exits 1.

## Missing Harness Capability

### Title

Feature Map Template and Verification Artifacts as Evidence

### Discovered While

US-010 (harness-gardener). The talk describes a "Feature Map" (shared
user-facing vocabulary for every feature) plus a CLI, so agents can launch
the app and record screenshots or video of the changed flow as review
evidence. About 70% of the speaker's tokens go to verification.

### Current Pain

Story `## Evidence` and `TEST_MATRIX.md` accept text only. There is no
place for a run artifact (screenshot, recording, trace). There is also no
shared name list for UI features, so "the button in the left bar" is
ambiguous between human and agent.

### Evidence

Not observed here (harness-only repo, no UI). Proposed so the first
consumer with a UI has a slot ready. Promote when a story's review needs a
visual proof that text evidence could not carry.

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
the consumer built this unprompted. E07 US-004 created a feature map
(`scripts/android/features/`, a `README.md` index plus one file per
feature) so cheap workers can drive and verify the APK, and E07 US-007
attached before-measurements, mockups, and emulator proof as story
evidence. The entry condition holds. Derive the template from that layout
rather than inventing one.

### Suggested Improvement

Diff against `docs/templates/`: add `product/FEATURE_MAP.md` (feature id,
user-facing name, entry point, owning product doc). Diff against
`docs/templates/story.md` `## Evidence`: allow `artifacts/<US-ID>/<file>`
links. Diff against `.harness/e2e.example`: show writing screenshots into
that folder.

### Risk

Normal.

### Status

proposed

## Missing Harness Capability

### Title

Model / Property Validation Row (TLA+, Lean, Property-Based Testing)

### Discovered While

US-010 (harness-gardener). The talk uses TLA+ for multi-device sync state,
Lean for a virtualization library, and UI fuzzing for property-based tests.
With agents doing the heavy writing, these are now affordable.

### Current Pain

The story `## Validation` table has Unit / Integration / E2E / Platform /
Release only. A story whose risk is a state machine or concurrency has no
row that asks "is there a model or property proof?".

### Evidence

Not observed here. The installed pstack plugin already ships
`create-formal-verification-skill`, so tooling exists to route to.

Consumer evidence (2026-12-08, read-only survey of `F:\Projects\DienChan`, which runs an older harness install, 66 `done` stories):
E07 US-007 owns a state machine: the Android BACK-button layer stack
(`app/src/layers.js`). It took 5 review rounds of fixes (`aefa6a7`,
`2000a23`, `1584873`, `4cc8dea`, `9df7b03`), and the final proof,
`scripts/check-layers.mjs`, already uses holdouts and mutants, a
hand-rolled property test. The entry condition holds.

### Suggested Improvement

Diff against `docs/templates/story.md` and
`docs/templates/high-risk-story/validation.md`: add a `Model/Property` row
(optional, "— unless the story owns a state machine, protocol, or invariant
library"). Diff against
`.claude/skills/harness-intake/references/pstack-routing.md`: add a row
pointing at `pstack:create-formal-verification-skill`.

### Risk

Normal (adds an optional row; removes nothing).

### Status

proposed

## Missing Harness Capability

### Title

deviation-scan Is a No-Op in the Push-to-Main Workflow

### Discovered While

US-010 dogfood `harness-gardener` sweep (ledger id `l1-scan-noop-on-main`).

### Current Pain

`.harness/deviation-scan.example` resolves the active story only from a
`story/<id>-*` branch name and exits 0 ("no story packet for this branch —
skipping") otherwise. Since US-006, stories push directly to `main`, so in
the documented workflow the L1 gate never fires. It is green while
checking nothing.

### Evidence

Reproduced 2026-12-07 at `8034422`: clone, `cp
.harness/deviation-scan.example .harness/deviation-scan`, commit
`src/a.py` containing `# HACK: workaround` on `main`, run the scan. The
output is `deviation-scan: no story packet for this branch — skipping.` and
rc=0. Expected: a marker finding plus an undeclared-file finding.

A second defect sits in the same block (found by the US-010
`harness-supervise` rerun): on a `story/*` branch, `id="${id%%-*}"` cuts
`story/US-010-harness-gardener` down to `US`. `find docs/stories -iname
"*US*"` then matches any packet, so `STORY_DIR` becomes `docs/stories` and
the Declared Files check pools every story's `files` fence. Observed output:
`deviation-scan: story packet = docs/stories`.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: when not on a `story/*`
branch, resolve `STORY_DIR` from the single packet whose `## Status` is
`in_progress` (fail loudly if there are several). On a `story/*` branch, take
the id as `US-<digits>` and match `<id>-*.md` or `<id>-*/execplan.md`
exactly, never a substring. Use `HEAD~N` or the
packet's recorded sync SHA from the workpad as `BASE`. Print `skip` only
when no story is `in_progress`.

### Risk

Normal (opt-in L1 hook; makes it stricter, removes nothing).

### Status

done (US-011)

## Missing Harness Capability

### Title

deviation-scan MARKER_RE Matches the US-XXX Placeholder

### Discovered While

US-010 dogfood `harness-gardener` sweep (ledger id
`xxx-marker-matches-placeholder`; tallied at count 1, so this is a
tiny-lane pull, not a promoted rule).

### Current Pain

`MARKER_RE` contains bare `XXX`, which matches the `US-XXX` placeholder in
`scripts/new-story.sh` (lines 10, 38, 42) and in every template. A project
whose `SOURCE_RE` covers scripts or templates gets false findings, and
agents learn to ignore the gate.

### Evidence

`grep -nE 'XXX' scripts/new-story.sh` at `8034422` returns three lines, all
the placeholder and none of them a workaround marker.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: replace `XXX` in
`MARKER_RE` with `(^|[^-A-Za-z])XXX([^A-Za-z]|$)` so `US-XXX` does not
match.

### Risk

Tiny.

### Status

done (US-011)

## Missing Harness Capability

### Title

deviation-scan Does Not Scan Untracked Files for Markers

### Discovered While

US-011 `harness-supervise` rerun (finding 3; pre-existing at `51833d9`).

### Current Pain

Check 1 builds its file list from `git diff` only, so an untracked source
file is never scanned for workaround markers. It is reported only when it is
also undeclared; once declared, a `# FIXME` in it passes before it is
committed.

### Evidence

Supervise reproduction in a temp clone: untracked `src/d.py` containing
`# FIXME later` is reported only as `new source file not in ... Declared
Files`; declaring it clears every finding.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: add `git ls-files --others
--exclude-standard` to `changed`, and for an untracked file treat every line
as added (`sed 's/^/+/' "$f"`).

### Risk

Tiny (opt-in L1 hook; stricter, removes nothing).

### Status

proposed

## Missing Harness Capability

### Title

deviation-scan Fallback Base Assumes the Main Branch Is `main`

### Discovered While

2026-12-08 consumer survey of `F:\Projects\DienChan` (US-011 scan run in a
temp clone).

### Current Pain

When a workpad records no `HEAD: <sha>`, or on a `story/*` branch, the scan
falls back to `git merge-base HEAD origin/main`, then `main`. A consumer whose
main branch is `master` gets the wrong base. In DienChan, `origin/main` is a
stale branch that diverged on 2026-11-22, so the fallback diffs against an
old fork point and reports every file added since then.

### Evidence

DienChan: current branch `master`, `origin/main` last commit `edc2fb0`
(2026-11-22), 26 of 66 workpads record a `HEAD:` SHA. The other 40 would hit
the fallback. With a workpad SHA (E07 US-007, base `31a04d4`) the scan was
correct: no false positive over the story's real commits, and an injected
`// HACK` in an undeclared `app/x.js` gave both findings.

### Suggested Improvement

Diff against `.harness/deviation-scan.example`: resolve the default branch
from `git symbolic-ref refs/remotes/origin/HEAD`, then `main`, then `master`,
and print which ref became the base. Allow a `DEVIATION_MAIN=<ref>` override.

### Risk

Tiny to normal (opt-in L1 hook; changes the base only when no SHA is
recorded).

### Status

proposed

## Missing Harness Capability

### Title

Story IDs Are Unique Only Within an Epic

### Discovered While

2026-12-08 consumer survey of `F:\Projects\DienChan`.

### Current Pain

`scripts/new-story.sh` and the story README let each epic restart at
`US-001`. Anything that resolves a story by id alone then becomes
ambiguous: the US-011 scan on a `story/US-007-*` branch exits 1 with
"several packets carry id US-007".

### Evidence

DienChan reuses 14 ids across its 8 epics (`US-001` to `US-013`, `US-027`).
`US-007` alone names 4 packets (E02, E03, E05, E07). Not hit in practice
yet, because DienChan branches are named `e07-us002`, not `story/*`.

### Suggested Improvement

Pick one: (a) make the canonical id epic-qualified (`E07-US-007`) in the
branch convention and in `packet_id`, or (b) have the scan accept an
epic-qualified branch (`story/E07-US-007-*`) and match on epic + id.
(a) touches the story-naming contract, so it needs a human decision.

### Risk

Normal (naming contract).

### Status

proposed

## Missing Harness Capability

### Title

Harness Scripts Have No Committed Tests (Including a Golden Install Test)

### Discovered While

2026-12-08 read-only codebase audit (seven-layer review: shape, static
analysis, testing, formal, runtime, feedback loop, agent judgment).

### Current Pain

`scripts/harness-check.sh`, `scripts/validate.sh`, and
`scripts/install-harness.sh` are proven only by reading and by ad hoc
fixtures built in a scratchpad and then lost. The repo has no `tests/`
directory and no `.harness/quick` hook of its own, so `validate.sh quick`
runs only the self-check. A regression in the scripts that keep the gates
honest is caught by `harness-supervise` (L2) or by a consumer, never by L0.

### Evidence

- `d2f9157`: "three verified defects passed review-by-reading" (skip with a
  non-zero exit reported as a pass, epic packets unvalidated, dangling
  citations).
- `8ea0076`: the CRLF fix "couldn't be empirically demonstrated" in the
  sandbox. No fixture was committed.
- `81d761f`, `1a670ce`, `1f76407`: three install defects found only by
  installing into a real consumer (LeanGoes-Dict). `install-harness.sh` is
  the most-churned script (11 commits of 39).
- 2026-12-08 baseline: `bash scripts/validate.sh quick` took 13.2 s on Git
  Bash/Windows with 6 lines of output. No test step exists to time.

### Suggested Improvement

One normal story:
- `tests/run.sh` (plain bash, no new dependency) with one fixture per fixed
  defect: skip with a non-zero exit fails, an epic packet missing
  `## Status` fails, a CRLF packet passes, a non-numeric
  `HARNESS_BUDGET_*` warns once, a shipped file citing an unshipped decision
  fails.
- A golden install test: run `install-harness.sh` into a temp git repo
  (empty, and one with an existing `CLAUDE.md` and `docs/`), then run
  `harness-check.sh` inside it. It must be green, and pre-existing
  non-harness files must survive.
- A repo-local `.harness/quick` that runs `tests/run.sh`. This repo only.
  It is not shipped in the install manifest.
Proof of the tests themselves: reverting each original fix makes its
fixture fail.

### Risk

Normal (adds a test runner, so it needs this story under the v0 scope rule).

### Status

done (US-013, `docs/stories/US-013-harness-script-tests/`, approved
2026-12-09; pushed `81862fe..237681b`)

## Missing Harness Capability

### Title

No CI Runs the Harness Gates on a Second Platform

### Discovered While

2026-12-08 codebase audit.

### Current Pain

Every gate runs only on the maintainer's Windows Git Bash. Behaviour that
differs by platform (awk CRLF handling, `find`/`sed` flavours) is invisible
until a consumer on another OS hits it.

### Evidence

`8ea0076`: the sandbox's awk normalised CRLF, so the CRLF bug could not be
reproduced there. The same awk on another platform does not. The repo has
no `.github/` directory.

`docs/GARDEN_LEDGER.md` row `platform-masked-defect` (sweep 2026-12-09,
status `proposed`, enforced at this item): two files where MSYS hid a
defect on Git Bash. In `scripts/harness-check.sh`, MSYS gawk stripped `\r`
on read (`8ea0076`, then US-013 D2, a real shipped CRLF `## Status` parse
defect). In `scripts/commit-lint.sh`, MSYS bash dropped a trailing `\r` in
`$(...)`, so mutation `AC9-crlf` survived (US-013 workpad, Mutation Log).

### Suggested Improvement

After the tests item above ships: a single Linux workflow that runs
`bash scripts/validate.sh quick` (which then includes `tests/run.sh`) on
push to `main`. This repo only. It is not shipped to consumers.

### Risk

Normal (new infrastructure, so it needs its own story).

### Status

implemented — US-018 (`docs/stories/US-018-linux-ci-quick-gate.md`),
2026-12-10: `.github/workflows/quick.yml`, green on `main` and red on an
injected defect.

## Missing Harness Capability

### Title

Shell Gates Are Not Linted

### Discovered While

2026-12-08 codebase audit.

### Current Pain

The harness's gates are bash under `set -euo pipefail`. Silent exits and
unquoted expansions are found by review or at run time, not before.

### Evidence

- Ledger `silent-exit-under-pipefail`: 3 hits in
  `.harness/deviation-scan.example` during US-011.
- `452b78e`: a non-numeric budget printed raw shell errors.

### Suggested Improvement

Add `shellcheck` over `scripts/*.sh` and `.harness/*.example` to this
repo's `.harness/quick`. If `shellcheck` is not installed, print
`skip: shellcheck not installed (install it to lint shell gates)` and
continue. Do not stay silent, and do not fail the rung on a missing tool.

### Risk

Tiny/normal (rides on the tests story's `.harness/quick`).

### Status

implemented (US-016, `docs/stories/US-016-shellcheck-quick-gate.md`):
`.harness/quick` lints `scripts/*.sh`, `.harness/*.example`,
`.harness/quick` and `tests/run.sh`; the 37 baseline findings were fixed
with no disable directive.

## Missing Harness Capability

### Title

harness-supervise Findings Are Not Fed Back Into the Garden Ledger

### Discovered While

2026-12-08 codebase audit (git history mining).

### Current Pain

L2 keeps catching defect classes that an L0 check could catch, and each
finding is fixed once and forgotten. Nothing asks "could L0 have caught
this?", so the same class can be caught again by judgment instead of being
mechanised.

### Evidence

6 of 13 `fix` commits are "apply supervise findings": `8ea0076`,
`3eb597b`, `cfe0846`, `452b78e`, `1f6d379`, plus `1f76407` (the deferred
dogfood pass). The unshipped-decision-citation class was rediscovered 3
times before becoming the US-012 check.

### Suggested Improvement

Add a final step to `.claude/skills/harness-supervise/SKILL.md`: for each
finding, append or update a `docs/GARDEN_LEDGER.md` row and note whether
an L0/L1 check could have caught it. The gardener then tracks the ratio of
L2 findings to L0 findings per story. The target is for that ratio to fall
over time.

### Risk

Tiny (skill text plus ledger rows).

### Status

implemented (tiny lane, 2026-12-10): `harness-supervise` Step 6 "Ledger
feed" appends or updates a ledger row per defect finding, tagged
`L2 (supervise <story>)` and `L0-catchable: yes|no`, without changing a
row's `status`. `harness-gardener` reports the unpromoted
`L0-catchable: yes` supervise rows as "L2 debt" in each sweep. The six
historical "apply supervise findings" commits were not backfilled.

## Missing Harness Capability

### Title

Deprecated harness-git-land Is Still Shipped to Consumers

### Discovered While

2026-12-08 codebase audit (layer 1: legacy APIs agents may copy).

### Current Pain

A deprecated skill in the payload is a legacy pattern that an agent can
still discover, list, and follow, and every skill listing pays tokens for
it.

### Evidence

`scripts/install-harness.sh:459` ships
`.claude/skills/harness-git-land/SKILL.md`. Its own description says
"DEPRECATED ... Do not invoke for normal stories".

### Suggested Improvement

Drop it from the install manifest, and keep it in this repo only as a
reference. Alternatively, delete it outright.

### Risk

Needs human decision (removes a shipped surface; replacing the feature
workflow is an L3 category).

### Status

implemented (human decision 2026-12-08: drop from the payload and keep
in this repo as reference). The manifest no longer lists it, and
`harness-check.sh` holds it in `local_only_skills`, failing if it is
re-added to the manifest. Proof: a temp-copy fixture that re-adds it fails
with "manifest ships local-only skill", a new unlisted skill still fails,
and a fresh `install-harness.sh -y` into an empty repo installs 10 skills
without `harness-git-land`, with `harness-check` green there. Consumers that
installed earlier keep their copy. The installer does not delete files.

## Missing Harness Capability

### Title

Task Loop Step 6 Questions Are Prose That Checks Could Answer

### Discovered While

2026-12-08 codebase audit (layer 7: instructions to move out of prose).

### Current Pain

`CLAUDE.md` Task Loop step 6 asks 9 questions in prose on every run.
Several have mechanical answers.

### Evidence

Ledger `status-gate-prose` (count 3, `promoted-L0` by US-019 for the
status-gate question). Mechanisable candidates:
"is the story status at the correct gate" (a `done` packet whose
`## Evidence` still reads Pending), "was the correct skill used for each
git operation" (a commit in the story range without a `Why:` line), "was
the workpad updated throughout" (the workpad untouched in the story's
commit range).

### Suggested Improvement

When `status-gate-prose` reaches count 3, or causes a real miss, add those
checks to `harness-check.sh` and delete the matching prose questions.
Keep the questions that need judgment ("did product truth change?").

### Risk

Normal (deleting prose that a check replaces is allowed; deleting a check
is not).

### Status

proposed (partly done in US-019: the "correct state-machine gate" question
is now an L0 rule in `scripts/harness-check.sh` and was deleted from
`CLAUDE.md`. Still prose: "correct skill per git operation" and "workpad
updated throughout").

## Missing Harness Capability

### Title

HARNESS_BACKLOG.md Grows Without Bound

### Discovered While

2026-12-08 codebase audit (token cost).

### Current Pain

Agents read the backlog as a source file. Implemented and rejected items
stay inline, so every read pays for closed history.

### Evidence

`docs/HARNESS_BACKLOG.md` was 752 lines with 15 items before this entry.
It is the second most-churned file (17 commits).

### Suggested Improvement

Move `implemented`/`rejected` items to `docs/HARNESS_BACKLOG_ARCHIVE.md`,
leaving one line per item. Add a rule-budget `warn:` to `harness-check.sh`
for the live backlog length.

### Risk

Tiny.

### Status

proposed

## Missing Harness Capability

### Title

Gardener Has No One-Shot Audit Mode

### Discovered While

2026-12-08 analysis of an external "make the codebase harder for agents to
break" audit prompt against `harness-gardener`.

### Current Pain

The gardener finds recurring weeds by pattern. It never measures feedback
loop speed, never mines `git log` for real failures, and never reviews
layers it has no regex for (tests, runtime, formal). A new consumer repo
gets no baseline. The 2026-12-08 audit had to be done by hand.

### Evidence

The 2026-12-08 audit found the items above from timings and `git log`.
None of them came from a marker scan, and none were in the ledger.

### Suggested Improvement

Add `audit` as a third mode in `.claude/skills/harness-gardener/SKILL.md`,
alongside `diff` and `sweep`. Read-only, report-only. Steps:
1. Time each configured `validate.sh` rung and record its output line count.
2. Mine `fix`/`revert` commits and high-churn files, and seed ledger rows
   with `impact` filled in (so they qualify for promotion at once).
3. Fill one table row per layer (shape, static, testing, formal, runtime,
   feedback, judgment), each with evidence or "Not warranted: <reason>".
4. Output 8–12 items, each with an effort and a verification command.
   Each item lands as a backlog entry.
Adoption: run it once after installing the harness into a consumer repo.

### Risk

Normal (skill change).

### Status

proposed

## Missing Harness Capability

### Title

Growth Rule Placement Ladder Has No Test, Runtime, or Formal Layer

### Discovered While

2026-12-08 comparison of `docs/HARNESS.md` → `## Growth Rule` with the
seven-layer model (codebase shape, static analysis, testing, formal
methods, runtime, feedback loop, agent judgment).

### Current Pain

The ladder is structure, then check, then skill, then prose. A lesson whose
right home is a regression test, a property test, or a runtime assertion
has no rung, so it falls through to a skill or prose.

### Evidence

Ledger `crlf-justification-comment`: the right fix is a CRLF fixture (a
test), not a check and not prose. The Phase 4 "Model/Property validation"
item already needs a formal/property rung.

### Suggested Improvement

Diff against `docs/HARNESS.md` → `## Growth Rule` and gardener Step 5:
insert, after the L0/L1 check rung, (3) a test or fixture that reproduces
the failure, and (4) a runtime assertion, property test, or model check,
only when the story owns a state machine, protocol, or invariant. Skill and
prose become rungs 5 and 6.

### Risk

Needs human decision (changes the Growth Rule placement order).

### Status

implemented (human decision 2026-12-08). `docs/HARNESS.md` →
`## Growth Rule` and gardener Step 5 now have six rungs: structure, check,
test or fixture, invariant or model, skill, prose. The ledger status values
gain `promoted-test` and `promoted-invariant` (in this repo and in the seed
template).

## Missing Harness Capability

### Title

Commit Message Rules and Secret Patterns Live Only in Skill Prose

### Discovered While

2026-12-08 review of the `harness-git-*` skills (US-014 intake, lane B).

### Current Pain

`harness-git-commit` states the subject limit (72 chars), the conventional
types, and the required `Why:` line in prose. Nothing checks them. The
secret patterns are written twice, as a glob list in commit step 1 and as a
regex in push step 4, and can drift apart.

### Evidence

9 of 44 commit subjects exceed 72 characters (for example `26c95be`, 88
chars; `d2f9157`, 89 chars), so the rule has recurred 3 or more times. 3
subjects are not conventional (`0ccd8b0` and two other squash merges). Only
`6cf33e3` lacks `Why:`, so that part of the prose works.

### Suggested Improvement

- `scripts/commit-lint.sh --message-file <f>`: checks the type, the subject
  length (72 or less), and a `Why:` line, and each failure states the fix.
  `harness-git-commit` writes the message to a file, lints it, then runs
  `git commit -F <f>`. Linting runs at commit time only, because the push
  range may hold other sessions' commits, which are accepted as-is.
- `scripts/secret-scan.sh [--staged | <range>]`: one pattern list, used by
  commit step 1 and push step 4.
- Both scripts ship in the install manifest. Cases go into US-013's
  `tests/run.sh`.

### Risk

High-risk (hard gate: audit/security, because it changes where the secret
patterns live). Awaiting human acknowledgement. Proposed to fold into US-013.

### Status

done (folded into US-013, `docs/stories/US-013-harness-script-tests/`,
approved 2026-12-09). Follow-up proposal: "Secret-File Pattern Is
Case-Sensitive".

## Missing Harness Capability

### Title

Secret-File Pattern Is Case-Sensitive

### Discovered While

2026-12-08, second `harness-supervise` run on US-013 (`scripts/secret-scan.sh`).

### Current Pain

`scripts/secret-scan.sh` matches `.env`, `*.pem`, `*.key` and the rest
case-sensitively, so `.ENV`, `X.PEM`, or `Secrets/` pass. The old push
regex had the same gap; on case-insensitive file systems (Windows, macOS
default) such names are common.

### Evidence

Reproduced 2026-12-08 on the US-013 working tree: staged `.ENV` and `X.PEM`
→ `ok: secret-scan: 2 path(s) checked, no secret-file match.`, exit 0.

### Suggested Improvement

Match the lowercased path (`${p,,}`) against the pattern, with a
`tests/run.sh` case for upper- and mixed-case names and a mutation proof.

### Risk

High-risk (audit/security hard gate: it changes the secret-file pattern,
an `[INVARIANT]` of US-013). Needs human ratification.

### Status

done (US-015, `docs/stories/US-015-case-insensitive-secret-scan/`, approved
2026-12-10). The fold is ASCII-only (`LC_ALL=C`).

## Missing Harness Capability

### Title

Quick Gate Takes Over 90 Seconds on Git Bash

### Discovered While

2026-12-09 `harness-gardener` sweep `1f6d379...80f07b7` (follow-up to the
US-013 AC7 Note).

### Current Pain

`bash scripts/validate.sh quick` runs every commit and push. Since US-013
it takes about 1m40s on Windows Git Bash, so an agent runs it twice per
commit-and-push cycle and pays over three minutes. A gate that slow invites
skipping it, or calling `tests/run.sh` with `TESTS_ONLY` in its place.

### Evidence

US-013 workpad, AC7 Note: real 1m51s (user 38s, sys 2m04s) for 18 cases,
then 1m37s for 22 cases after D5. The slowest cases each take 18-22 s run
alone, and each `harness-check.sh` run takes ~8 s even on a fixture with no
story packets. Sys time dominates: the cost is process creation on Windows,
not the checks themselves. Rerun 2026-12-09 at `80f07b7`: about 1m40s.

### Suggested Improvement

Profile one `harness-check.sh` run and count the subprocesses it creates per
packet and per manifest entry. Fold per-line `grep`/`sed`/`awk` calls into a
single pass where possible. Share one fixture copy across the cases that only
read it. Keep every case: the goal is fewer process creations, not less proof
(US-013 AC7 forbids dropping cases).

### Risk

Normal (changes gate scripts and the regression suite; the mutation log
must still show every case killed).

### Status

proposed

## Missing Harness Capability

### Title

Installer Mangles a Quoted `~/` Directory

### Discovered While

2026-12-10, US-016 (fixing shellcheck SC2088 in `scripts/install-harness.sh`).

### Current Pain

`expand_path` in `scripts/install-harness.sh` strips the prefix with
`${1#~/}`. Bash tilde-expands that pattern to `$HOME/`, so the strip never
matches a literal `~/`. `--directory "~/proj"` (quoted, so the shell does not
expand it) installs into `$HOME/~/proj`. shellcheck does not flag this line.

### Evidence

At `4407b46`: `HOME=/h`, `expand_path "~/foo"` prints `/h/~/foo`
(US-016 workpad Notes). No `tests/run.sh` case covers `expand_path`.

### Suggested Improvement

In `scripts/install-harness.sh`, change `"${1#~/}"` to `"${1#\~/}"`. Add a
`tests/run.sh` case that installs with `--directory "~/<dir>"` under a
temporary `HOME` and expects the files at `$HOME/<dir>`, red before the fix.

### Risk

Normal (shipped installer behavior; needs a regression case).

### Status

implemented (US-017, `docs/stories/US-017-installer-target-paths.md`):
`${1#\~/}`, proven by `case_install_tilde_target` (red before the fix).

## Missing Harness Capability

### Title

Story Template Still Describes the PR Gate

### Discovered While

2026-12-10, US-016 (`scripts/new-story.sh` scaffold).

### Current Pain

`docs/templates/story.md` (shipped) carries a state-machine comment that
says "PR linked", "human approves PR" and "PR merged". The PR gate was
retired; `docs/HARNESS.md` → `### State Machine` says no PR is required.
Every new story starts with stale text that the agent must hand-fix.

### Evidence

`docs/stories/US-016-shellcheck-quick-gate.md` as scaffolded at `4407b46`;
US-014 and US-016 both replaced the comment by hand.

### Suggested Improvement

In `docs/templates/story.md`, replace the comment with a pointer:
`<!-- State machine: see docs/HARNESS.md → ### State Machine (no PR gate). -->`.
Consider an L0 check in `harness-check.sh` for `PR` wording in templates.

### Risk

Tiny (shipped template text only).

### Status

proposed

## Missing Harness Capability

### Title

Installer Rejects a Windows Drive Path

### Discovered While

2026-12-10, US-016 harness-supervise run.

### Current Pain

On Git Bash, `install-harness.sh --directory C:/...` fails with "Parent
directory does not exist": the path is read as relative. `/c/...` works.
A Windows user who copies a path from Explorer hits this first.

### Evidence

US-016 supervise report (story `## Evidence`): `--directory C:/<tmp>` →
"Parent directory does not exist"; the same target as `/c/<tmp>` installs.

### Suggested Improvement

In `scripts/install-harness.sh` `expand_path`/`make_absolute_parent`, treat
`[A-Za-z]:/*` and `[A-Za-z]:\*` as absolute (convert with `cygpath -u` when
it exists). Add a `tests/run.sh` case that runs only where `cygpath` exists,
and says `skip:` visibly elsewhere.

### Risk

Normal (shipped installer behavior, platform-specific).

### Status

implemented (US-017, `docs/stories/US-017-installer-target-paths.md`):
`expand_path` converts `[A-Za-z]:[/\\]*` with `cygpath -u` where it exists,
proven by `case_install_drive_target` with a stub `cygpath` on every
platform (no skip path needed) and by hand with the real one.

## Missing Harness Capability

### Title

Status-Gate Check Misses Common Spellings

### Discovered While

US-019 `harness-supervise` adversarial probes (2026-12-10).

### Current Pain

The US-019 rules in `scripts/harness-check.sh` match only the exact forms
the ACs name, so a closure claim written another way slips through, and the
deleted prose question still lives in one skill.

### Evidence

Probes in temp copies, all on a story that is not `done` (or a `done`
story for Evidence):

- Pass but should fail: backlog `Implemented (US-958)` and
  `**implemented** (US-958)`; ROADMAP `* [x] ... (US-954)` and
  `1. [x] ... (US-955)`; Evidence `Pending review`, `Pending: CI run`,
  `**Pending**`, `_Pending_`, `* Pending`.
- Fail but arguably should pass: a ROADMAP `- [x]` or an Evidence
  `Pending` line inside a fenced code block.
- `.claude/skills/harness-intake/SKILL.md` done-checklist still reads
  "Story status at the correct state-machine gate".

### Suggested Improvement

Match `implemented` case-insensitively and through `**`/`_`; parse `*` and
numbered task bullets; treat an Evidence line that starts with `Pending`
(after bullet and emphasis) as pending; skip fenced blocks. One
`tests/run.sh` fixture per spelling. Delete the intake checklist line.
Human decision 2026-12-10: a story mentioned only as context (a follow-up
ID) still fails; accepted.

### Risk

Tiny (tightens an existing L0 rule; fixtures prove it).

### Status

implemented 2026-12-11 (tiny lane, no packet): `scripts/harness-check.sh`
matches every spelling above and skips fenced blocks (backtick and tilde);
`tests/run.sh` cases `status_gate_pending_spellings`,
`status_gate_backlog_spellings`, `status_gate_roadmap_spellings` (each was
red on the old script); intake checklist line deleted.
