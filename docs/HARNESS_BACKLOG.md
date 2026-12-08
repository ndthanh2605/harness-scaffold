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

implemented in US-012, awaiting human review (set to `done (US-012)` when the story is done)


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
