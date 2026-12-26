# Harness

The project goal is to provide a reusable operating harness that lets humans and
agents turn a future product spec into safe, validated work.

The app is what users touch. The harness is what agents touch.

## Mental Model

```text
------------------+
| Human intent    |
+------------------+
         |
         v
+------------------+
| Feature intake   |
+------------------+
         |
         v
+------------------+
| Story packet     |
+------------------+
         |
         v
+------------------+
| Agent work loop  |
+------------------+
         |
         v
+------------------+
| Product delta    |
+------------------+
         |
         v
+------------------+
| Validation proof |
+------------------+
         |
         v
+------------------+
| Harness delta    |
+------------------+
         |
         v
+------------------+
| Next intent      |
+------------------+
```

Every task has two possible outputs:

1. Product delta: app code, tests, API shape, data model, or product docs.
2. Harness delta: docs, templates, validation expectations, backlog items, or
   decision records that make the next task easier.

## Harness v0 Scope

Harness v0 includes:

- Agent entrypoint.
- Empty product documentation structure.
- Feature intake and risk lanes.
- Story templates.
- Decision log template.
- Validation report template.
- Test matrix placeholder.
- Harness growth backlog.
- Git workflow skill contracts (`.claude/skills/`).

Harness v0 deliberately excludes:

- A project-specific `SPEC.md`.
- Pre-sliced product domains.
- A locked application stack.
- App source scaffolding.
- Package scripts.
- Test runner config.
- CI workflows.
- Database migrations or infrastructure.

Those should arrive only when a selected story needs them.

## Source Hierarchy

```text
User-provided spec or prompt
  input material for first buildout or future changes

docs/product/*
  current product contract derived from accepted input

docs/stories/*
  story-sized work packets and historical evidence

docs/TEST_MATRIX.md
  behavior-to-proof control panel

docs/decisions/*
  why the contract changed

.claude/skills/*
  git workflow skill contracts (commit, push, pull, land) invoked during execution
```

Before implementation, product docs describe intent. After implementation,
product docs plus executable tests become the living contract.

## Spec Lifecycle

Harness v0 starts without a tracked project spec. When the human provides a
specification, treat it as input material, not as a permanent operating manual.
Use it to populate product docs, story packets, architecture decisions, and
validation expectations during the first buildout.

After the specification has been decomposed, do not keep extending it as the
living product plan. Ongoing work should update the smaller product docs,
stories, test matrix, and decision records.

Ongoing work should enter the harness as one of these input types:

- New spec: a project specification that needs to become product docs and
  initial story candidates.
- Spec slice: a selected behavior from the provided spec.
- Change request: a bounded behavior change, bug fix, or product refinement.
- New initiative: a larger product area that needs multiple stories.
- Maintenance request: dependency, architecture, performance, security, or
  operational work.
- Harness improvement: a process, template, proof, or agent-instruction change.

The spec-to-work loop is:

```text
human intent or supplied spec
  -> classify input type
  -> update or create product contract
  -> create story packet or initiative notes when needed
  -> define validation proof
  -> implement or document the blocker
  -> update product docs, stories, test matrix, and decisions
  -> capture harness friction
```

Large product areas should use scoped initiative notes instead of a second
monolithic specification. An initiative should explain the goal, affected
product docs, candidate stories, validation shape, open decisions, and exit
criteria. If initiative work becomes a repeated pattern, add a template or
proposal to `docs/HARNESS_BACKLOG.md`.

## Execution Phase

Stories move through a defined execution state machine. Agents follow the
default posture rules and honor quality gates at every transition. The state
machine applies to both the Normal lane (single `story.md` packet) and the
High-Risk lane (multi-file bundle — the `## Status` field lives in
`execplan.md`).

### State Machine

Transition the story `## Status` field only when the gate for that state is
fully met. Never advance status optimistically.

| From | To | Gate |
|---|---|---|
| `todo` | `in_progress` | Agent creates the story's worktree (`harness-git-worktree`) and works only there, runs `harness-git-pull`, fills in the workpad sibling (`scripts/new-story.sh` created it with the packet), begins implementation |
| `in_progress` | `human_review` | Workpad Plan + AC checked off, validation green and recorded in the packet's `## Evidence` (no line starting "Pending"; `harness-check.sh` fails it), any plan deviations recorded and ratified (see Plan Deviation Protocol), no uncommitted changes. The `harness-supervise` skill (L2, see Enforcement below) runs here — additive: the gate itself is unchanged, the human now receives a pre-triaged report alongside the agent's summary. No PR is required — the agent presents the work (commits, diff, summary) in chat. |
| `human_review` | `merging` | Human approves in chat; the agent records the approval in the workpad Notes. Auto lane: the checks under **Auto lane** below stand in for the approval |
| `human_review` | `rework` | Human posts actionable feedback |
| `rework` | `in_progress` | Agent resets workpad, re-implements |
| `merging` | `done` | Story branch landed on `origin/main` as a fast-forward (`harness-git-push`), test matrix row updated, Evidence complete. Once the `done` commit is pushed too, the worktree is removed (`harness-git-worktree`) |
| `any` | `blocked` | External blocker documented, human action needed |

Each normal or high-risk story has its own `git worktree` on branch
`story/<ID>-<slug>` (`story/<epic>-<ID>-<slug>` in an epic), so parallel
sessions never share a working tree. In ff mode (below) the packet is committed
and pushed on the main branch first, and the story branch syncs by rebase and
is not pushed before `merging`. Tiny work has no packet and stays on the main
branch.

**Git mode.** The one-line file `.harness/git-mode` holds `ff` or `pr`. No file
is `ff`: the table above, where every story lands on the main branch as a
fast-forward push. `pr` is for a main branch the host protects (required
reviews or checks), which refuses that push: nothing is pushed to the main
branch, and every story lands by a pull request that the host merges. Any other
value makes `new-story.sh` and `story-worktree.sh` refuse, so a typo never
falls back to the other flow. PR mode changes these gates; the others stay as
above:

| Transition | PR mode |
|---|---|
| `todo` → `in_progress` | `story-worktree.sh start <ID> <slug>` creates the story branch from the main branch before the packet exists; `new-story.sh` writes the packet in the worktree, and it is committed on the story branch. The ID is the story's key in the team's tracker (`PROJ-123`; a letter, then letters, digits or `_`, a dash and digits, so `R2D2-45` and `MY_PROJ-1` fit), or one the human gives, never the next local number: the tracker keeps it unique, and the duplicate-ID check of `harness-check.sh` still fails a clash. `start` checks `## Blocked By` only for a packet already on the main branch. |
| `in_progress` → `human_review` | First one close-out commit sets the packet's status to `done`, completes Evidence, updates the test matrix row and closes any backlog or roadmap item the story finishes. Then `harness-supervise` runs on the story branch, so its report covers that Evidence. Then `harness-git-push` pushes the story branch and opens the pull request, with the supervise report in its body. The pull request review is the human review. |
| `human_review` → `rework` → `in_progress` | Changes requested on the pull request. Fixes are pushed to the same branch, which takes in a newer main branch by merge, never by rebase: it is shared once pushed. |
| `human_review` → `merging` | The pull request is approved on the host. |
| `merging` → `done` | The host merges the pull request; the agent never merges it. Then `story-worktree.sh remove` deletes the worktree and branch, also after a squash or rebase merge. |

In PR mode the packet's status reaches the main branch only with the merge, so
the main branch never reads `done` for a story that has not landed, and the
status gate of `harness-check.sh` (a closed backlog or roadmap item needs its
story `done`) holds in every commit of the branch. Until the merge, the pull
request's state, not the packet on the branch, is the story's state; a pull
request closed without a merge leaves nothing on the main branch.

**Auto lane.** A repository opts in with the one-line file `.harness/auto-lane`
holding `on`; no file, or anything else, is off, the table above unchanged.
Only a human writes the file. For a story intake put in the auto lane
(`docs/FEATURE_INTAKE.md` → Lanes, Auto; intake wrote `Lane: auto` in the
workpad Notes), the agent itself moves `human_review → merging` when every
check below holds, and records each with its proof in the workpad Notes in
place of the human's approval:

1. The intake conditions still hold over the story's whole range: 0 risk flags,
   no hard gate, no L3 category, and none of the files the Auto conditions in
   `docs/FEATURE_INTAKE.md` exclude changed.
2. `.harness/deviation-scan` passes without printing `skip` (a skip checked
   nothing): no new source file outside Declared Files, no unmarked workaround,
   and no file outside Declared Files in a commit whose scope names the story
   (`harness-supervise` checks the commits that do not). The workpad records
   no deviation; ratifying one is a human's call, so any deviation ends the
   auto lane.
3. `bash scripts/validate.sh quick` is green on the story's last commit before
   the records commit.
4. `harness-supervise` ran independently and its report is clean: every item
   under "Needs your decision" reads `none`, and the report does not start
   `Not independent`.
5. `harness-gardener diff <main branch>` over the story's range ran in a fresh
   subagent, as supervise does, and its report is recorded in the workpad. That
   subagent marks each finding a nit (wording, layout or a name, no effect on
   behaviour or proof) or not, and every finding must be a nit. Nits are
   recorded, not fixed: a fix changes the range after the supervise pass.

The records commit comes last: it holds only the workpad and any
`docs/GARDEN_LEDGER.md` rows, and those two files need not be in Declared
Files. Then ff mode lands the story as above (`harness-git-push`). PR mode runs
the checks after its close-out commit (Git mode table above), makes the records
commit, and opens the pull request with the supervise and gardener reports in
its body; that is all the lane adds in PR mode. Branch protection alone never
merges: a human does, or an auto-merge or merge queue a human set up, once the
host's rules (required checks, and any review it still requires) pass. The
agent never merges, approves or turns on auto-merge. When any check fails, the agent writes
`Auto lane: dropped — <check>` in the workpad Notes and the story stops at
`human_review` for the human, in the normal lane from then on.

Story-execution status (`todo … done`) is distinct from behavior-proof
status in `TEST_MATRIX.md` (`planned … implemented … retired`). Both stay.
See this project's own `docs/decisions/` for the rationale, where tracked locally.

### Default Posture

1. **Reproduce before changing** — confirm the current broken or missing
   behavior (for bugs) or confirm the feature is absent (for new work) before
   editing code. Record the reproduction signal in workpad Notes.
2. **Workpad-first** — update the workpad sibling's plan before writing
   implementation. Planning lives in the file, not in the agent's memory.
3. **Sync before editing** — invoke the `harness-git-pull` skill before any
   code changes. Record the sync result in workpad Notes.
4. **Status gates** — only transition story status when the gate for that
   state is fully met. Do not advance status optimistically.
5. **Scope discipline** — out-of-scope improvements discovered during
   execution go to `HARNESS_BACKLOG.md`, not into the current story.
6. **Operate autonomously until truly blocked** — `blocked` is an escape hatch
   for external blockers (missing auth, missing required tool, required human
   decision after exhausting all fallbacks). It is not a shortcut for
   difficult problems. But difficult is not the same as plan-breaking: when a
   surprise forces you off the approved plan across an `[INVARIANT]`, do not
   improvise a workaround — follow the Plan Deviation Protocol below.

### Plan Deviation Protocol

The default posture keeps an agent moving autonomously. This protocol is the
sanctioned middle path between "push through" and `blocked`: it fires when
reality diverges from the approved plan but work could still proceed. It exists
so that plan changes **surface and get ratified** instead of being silently
worked around — the failure mode that hurts most when implementation runs in
auto-accept on a fast or weak model.

**Invariant markers.** Plans, stories, and execplans tag load-bearing items so
the line between "must not change" and "free to decide" is explicit:

- `[INVARIANT]` — load-bearing. Interfaces and signatures, the data model, the
  declared file list, dependency choices, architecture constraints, and an
  acceptance criterion's proof method. Must not change without a ratified
  deviation (or a decision record for cross-cutting choices).
- `[FLEX]` — implementer's discretion. Internal structure, naming, helper
  decomposition. Adjust freely; a one-line Deviations note is enough.

Anything a plan does not mark is treated as `[INVARIANT]` by default — when in
doubt, it is load-bearing.

**What counts as a deviation.** Any departure from the approved plan that
crosses an `[INVARIANT]`:

- changing a declared interface, signature, or data model;
- swapping or adding a dependency;
- creating, modifying, renaming (to) or deleting a file or module not in the
  plan's `## Declared Files` list, also in a commit made for the story later on
  (the story's own packet, workpad, bundle and `<ID>-artifacts/` folder, and
  the records and close-out files `docs/TEST_MATRIX.md`,
  `docs/HARNESS_BACKLOG.md`, `docs/HARNESS_BACKLOG_ARCHIVE.md`,
  `docs/ROADMAP.md` and `docs/GARDEN_LEDGER.md`, are exempt);
- changing an acceptance criterion's proof method;
- bending an architecture constraint;
- introducing a workaround, `TODO`/`FIXME`/`HACK`, or a suppressed
  warning/type error to make something pass.

**Procedure.** When a deviation is forced:

1. **Stop at the deviation point.** Do not implement the crossing change yet.
2. **Record it** in the workpad `## Deviations` section: what was planned, what
   you did or propose instead, why, which `[INVARIANT]` it crosses, and the
   proposed resolution.
3. **Do not ship an unratified invariant crossing.** Implement the parts that
   do not cross an invariant, leave the crossing change for human ratification,
   and set status to `blocked` if you cannot make further progress without it.
4. A `[FLEX]` adjustment needs only the one-line Deviations note, then continue.

**Deviation vs. blocked.** `blocked` means an *external* obstacle stops all
progress (missing auth/tool/decision). A *deviation* is *internal*: the plan no
longer matches reality and you could proceed — but must not silently cross an
invariant. A deviation may escalate to `blocked` if the crossing change is the
only way forward.

**Enforcement.** Enforcement runs through four named levels — never let a
weaker level imply a stronger one. The goal is cheaper gates wherever one
catches the same failure, not fewer gates: every level below still catches
what it always caught, with human review remaining the backstop at the
`in_progress → human_review` gate.

- **L0 — structural/mechanical (always on).** `scripts/harness-check.sh` —
  the base of `validate:quick` — fails when a `done` story still carries an
  unratified (`open`) deviation in its workpad, in any wording
  (`(status: open, waiting for X)` too) but not in quoted text, checks that `## Declared
  Files` fences parse, and checks that the install manifest
  (`scripts/install-harness.sh`) and this repo's shipped skills agree in
  both directions: every file under a `.claude/skills/<name>/` directory
  (`SKILL.md` and its `references/` files alike) is in the manifest unless
  the skill is local-only, and every manifest entry exists. Where the installer exists, it also fails when a
  shipped file (a manifest source, or the managed block of `CLAUDE.md`)
  cites a numbered decision record (`docs/decisions/<NNNN>-*`, `Decision
  <NNNN>`, `ADR-<NNNN>`), because the installer ships none; cite the section
  of this file that states the rule instead. On the same files, and the scout
  hook's, it fails on a story ID of the harness repository (`US-<n>`), which
  means nothing in a consumer repo; the example IDs `US-001` and `US-007` pass.
  It also fails when git tracks a
  rung hook (`.harness/quick`, `integration`, `e2e`, `platform`, `release`)
  without the exec bit, which `validate.sh` could not run in a Linux checkout;
  a hook that is a symlink is judged by the file it points to. It fails when a
  `.claude/skills/<name>/SKILL.md`, the project's own included, has no closed
  frontmatter block or no `description`, and warns (`warn:`) when its `name` is
  missing or other than `<name>`, which Claude Code accepts; the frontmatter is
  not parsed as YAML.
  About evidence it only warns (`warn: evidence:`, repeated at the end of
  `quick`), when a declared file of a `human_review` story changed after its workpad or its
  `TEST_MATRIX.md` row: renew them and tell the human, or go to `rework`.
  This needs no product code, so it runs even in a harness-only repo.
- **L1 — source markers (opt-in, project-level).** `.harness/deviation-scan`
  (shipped as `.harness/deviation-scan.example`) is a language-agnostic gate
  that fails on workaround markers added without a `DEVIATION:` note, on
  new source files missing from the active story's `## Declared Files`, and on
  any file changed by a commit of its range whose subject names a story
  (`type(ID): ...`, `type(ID,ID2): ...`) when that file is neither declared
  by one of those stories, nor exempt as above, nor named by a `### D<n>`
  entry of the story's workpad `## Deviations` (a rename counts as its new
  path only, so a move into a declared folder passes; a delete counts as the
  deleted path; commits already on the remote's default branch are left out,
  and counted on the summary line). It sees only commits whose subject names the story,
  so a commit made for a story takes the story ID as its scope. A
  project enables it by copying the example and wiring it into its
  `.harness/quick` hook.
- **L2 — evidence + independent rerun.** A claimed improvement, a
  `HARNESS_BACKLOG.md` item closing, or a story reaching
  `in_progress → human_review` requires a recorded `Evidence` field (what
  observation proves the claim is real) plus a fresh, independent agent
  re-verifying it — no external consumer required, a fresh fork with no
  shared context satisfies it. Mechanized by the `harness-supervise` skill
  (`.claude/skills/harness-supervise/SKILL.md`), invoked at the
  `in_progress → human_review` transition, which may confirm or flag L0–L2
  items only — it must escalate, never resolve, anything that touches an L3
  category below.
- **L3 — human confirmation.** Reserved for genuinely judgment-laden,
  not-mechanically-verifiable decisions: a deviation that changes a public
  interface/signature, swaps a dependency, or bends an architecture
  constraint (see "What counts as a deviation" above), and all five
  categories in `CLAUDE.md`'s Harness Change Policy — architecture
  direction, removing or weakening a validation requirement, changing the
  source-of-truth hierarchy, changing risk classification rules, and
  replacing the feature workflow. This list cannot demote itself, or any of
  the five Harness Change Policy categories, to a lower level without going
  through this same L3 gate.

Mechanically checkable deviations (an undeclared file, a workaround marker
without a `DEVIATION:` note) stay caught at L0/L1 as above — no change there.
Deviations that are hard to verify by pattern-matching stay at L3, unchanged.

Beyond these, recording deviations honestly remains the agent's responsibility.
`scripts/deviations.sh` is the read side: it lists every deviation recorded in
the workpads of the current tree, filterable by story, status and invariant. It
is a report, not a gate. A richer durable surface (a `harness-cli`
deviation/intervention record + a `story verify` gate) stays the future option
in `docs/HARNESS_BACKLOG.md`. This
project's own `docs/decisions/` records the rationale for the Plan Deviation
Protocol, config-driven validation, and the enforcement tiers, where tracked
locally.

### Blocked-Access Escape Hatch

When blocked after exhausting all documented fallbacks:

1. Add to workpad Confusions: what is missing, why it is needed, and what
   human action unblocks it.
2. Set story status to `blocked`.
3. Stop. Do not loop or stall indefinitely.

## Growth Rule

The harness grows from friction.

When an agent is confused, repeats manual reasoning, needs a new validation
command, discovers a missing rule, or sees a recurring failure pattern, it must
either improve the harness directly or add a proposal to `HARNESS_BACKLOG.md`.

**Where a lesson lands.** Put each lesson in the cheapest layer that catches
it, and stop at the first layer that works:

1. Structure: delete or wrap the misusable API, a type, or a folder/import
   boundary, so the mistake cannot be written.
2. An L0/L1 check (`harness-check.sh`, a `.harness/` hook, `deviation-scan`)
   whose failure message states the fix.
3. A committed test or fixture that reproduces the failure and runs in a
   validation rung, when no pattern can express it but a reproduction can.
4. A runtime assertion, property test, or model check (TLA+, Lean, Z3), only
   when the work owns a state machine, protocol, or invariant that example
   tests cannot cover.
5. A skill or playbook, when detection needs judgment.
6. Prose in `CLAUDE.md` or a doc, last. Write down why layers 1–5 cannot
   catch it.

A pattern earns a rule only after it recurs in three distinct locations
(different files, or later sweeps; repeats inside one file count once) or causes a real bug,
flaky run, or revert. Until then, fix the occurrence and record a tally. The
`harness-gardener` skill runs this routine periodically and keeps the tallies
in `docs/GARDEN_LEDGER.md`. Its one-shot `audit` mode gives a newly
installed repo a baseline from rung timings and `fix`/`revert` history. This ordering selects a layer only. It does not
change the L0–L3 enforcement levels above.

Editable harness surfaces are a closed, named list: skills (`.claude/skills/`),
docs, templates (`docs/templates/`), validation hooks (`.harness/`), and
decision records (`docs/decisions/`) — explicitly **not** application source,
per the v0 scope rule above. A `HARNESS_BACKLOG.md` proposal must state its
change as a diff against one of these named surfaces, not free prose, and must
carry an `Evidence` field proving the friction is real (see this project's own
`docs/decisions/` for the enforcement-tiers rationale, where tracked locally).

## Validation Ladder

Validation runs through a single language-agnostic runner so the harness adapts to
any stack without per-project script edits:

```text
scripts/validate.sh <rung>     rung ∈ quick | integration | e2e | platform | release
```

Each rung dispatches to a project-owned hook at `.harness/<rung>` (see
`.harness/README.md`). The scaffold ships the runner plus `.harness/*.example`
templates; a project copies an example to the real name and fills in its commands.

```text
quick        scripts/harness-check.sh + .harness/quick (both always run)
             format, lint, typecheck, unit tests, harness self-check
integration  .harness/integration — backend / database / provider / service
e2e          .harness/e2e — user-visible end-to-end flows
platform     .harness/platform — shell / desktop / mobile / deployment smoke
release      .harness/release — full suite, log checks, performance smoke
```

`scripts/harness-check.sh` validates the harness's **own** artifacts (story
sections, workpad siblings, `## Declared Files` fences, no unratified deviations or
"Pending" Evidence on done stories, no backlog `implemented` or ROADMAP `[x]` naming
a story that is not done, decision-record references, the test matrix, skill frontmatter,
the exec bit of tracked rung hooks) and needs no product code — so `validate:quick` is meaningful and green even in a harness-only repo.
`scripts/harness-doctor.sh` is not a rung: run it on demand to ask whether the
install itself is healthy (hooks that cannot run, a rung a story expects with no
hook, orphan workpads, skills naming missing files, and with `--source` managed
files that drifted from the harness). It only reads; exit 1 means it found a problem.

**Honest by construction.** A rung with no configured hook **fails** (the runner
exits non-zero); it is never falsely green. Agents must not claim a rung passes
until its hook exists and has been run. A project deliberately opts a rung out by
making its hook print `skip: <reason>` as its only output **and** exit `0`;
`validate.sh` shows the reason, and the gardener lists every opted-out rung with it
so a human can see when the reason no longer holds (a rung skipped for "no tests yet"
after tests exist). A bare `skip` still opts out but prints a `warn:` line asking
for the reason. Printing `skip` while still exiting non-zero is a failure, not an
opt-out. A hook that
skips one check prints a line starting with `skip:` (or `n/a:`, for a check that cannot
apply on this machine); the rung keeps its exit code,
but a passing rung then ends `passed with N skipped check(s)` and names each one.
Agents must not report such a rung as fully passed.

**Exit codes.** `validate.sh`, `harness-check.sh`, `harness-doctor.sh`,
`secret-scan.sh`, `commit-lint.sh`, every rung hook and `.harness/deviation-scan`
share one contract: `0` passed, `1` ran and found problems, `2` could not run, so
nothing was checked. `deviations.sh` only lists, so it exits `0` or `2`, never `1`.
This is the one statement of the rule; other files link here.

- **A missing tool is a skip, not a failure.** When a tool a check needs is not
  installed, print `skip: <reason>` (say which tool and how to get it) and go on
  with the other checks; the missing tool alone never makes the exit code
  non-zero. The skip rules above apply: a passing rung ends `passed with N skipped
  check(s)`, and a hook whose only output is the `skip:` line opts the rung out.
- **Exit `2` is for anything else that stops the run:** bad usage, a repository it
  cannot enter, a rung with no hook or a hook that is not executable, an unedited
  `.harness/*.example` ("not configured"), or a scan with nothing to scan (no packet
  for the branch, no diff base). A check that ran only in part, as when `grep`
  cannot read a file it scans, exits `2` too when the part that ran found nothing.
- **Map a wrapped tool's own `2` to `1`.** `validate.sh` reports a hook's `2`, `126`
  or `127` as "could not run" and exits `2`, and any other non-zero code as a
  finding. Only a tool that uses `2` for a finding needs this: GNU `make` exits `2`
  when a recipe fails, so a hook that ends on it maps the `2` itself:
  `make check || { rc=$?; [ "$rc" -ne 2 ] || rc=1; exit "$rc"; }`. `make` also
  exits `2` on its own setup errors (no makefile, "No rule to make target"),
  which that mapping would report as a finding, so check the target first:
  `make -n check >/dev/null || exit 2` before the line above (stderr stays, so
  the report shows why). GNU `make -n` still runs `+` recipe lines and `$(MAKE)`
  calls, so in a recursive Makefile the check is not free of side effects. `diff` and
  `grep` already exit `1` on a difference or no match and `2` on trouble (a
  missing file), so leave their `2` as "could not run".

When one part of `quick` found problems and another could not run, the rung exits
`1`. A caller that tests only for non-zero is unaffected; one that tells the two
apart fixes the setup on `2` and the change on `1`, and never reports either as a pass.
