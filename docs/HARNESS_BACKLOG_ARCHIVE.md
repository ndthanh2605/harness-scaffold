# Harness Backlog Archive

Closed items moved out of `docs/HARNESS_BACKLOG.md`, verbatim and in their
original order. `scripts/harness-check.sh` still applies the closure-claim rule
here. Append newly closed items at the end and leave one index line under
`## Archived` in the live backlog.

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

implemented 2026-12-11 (tiny lane, no packet): 17 closed items moved to
`docs/HARNESS_BACKLOG_ARCHIVE.md` with one index line each under
`## Archived`; `scripts/harness-check.sh` warns past
`HARNESS_BUDGET_BACKLOG` (default 800 lines) and applies the closure-claim
rule to the archive too; `tests/run.sh` case `backlog_budget_and_archive`.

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

implemented 2026-12-12 (tiny lane, no packet): Check 1 of
`.harness/deviation-scan.example` adds `git ls-files --others
--exclude-standard` to its file list and treats every line of an untracked
file as added. Temp-clone proof: declared untracked `src/d.py` with
`# FIXME later` gave `clean` rc 0 before, a marker finding rc 1 after; with
a `DEVIATION:` note it is clean rc 0; an undeclared untracked file still
fails Check 2.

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

implemented 2026-12-12 (tiny lane, no packet): the fallback base in
`.harness/deviation-scan.example` is the merge-base with `DEVIATION_MAIN`,
else `origin/HEAD`, else the first of `main`, `master`, `origin/main`,
`origin/master` that exists; the scan prints the ref it used, and a
`DEVIATION_MAIN` that is not a commit exits 1 with a message. Temp-clone
proof (default `master`, stale `origin/main`, `// HACK` committed before
the story): the old hook reported 2 findings from the stale base with
`origin/HEAD` set and without it; the new one is clean in both;
`DEVIATION_MAIN=origin/main` brings the 2 findings back;
`DEVIATION_MAIN=nope` exits 1.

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

implemented 2026-12-12 by US-020 with option (b) (human decision): ids stay
`US-NNN`; `.harness/deviation-scan.example` resolves `story/<epic>-<ID>-<slug>`
to the packet with that id under `docs/stories/epics/<epic>-*/` (exact epic
match), and an ambiguous unqualified branch names that form. Proof:
`tests/run.sh` case `deviation_scan_epic_branch`.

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

implemented 2026-12-12 by US-021: `audit` mode in
`.claude/skills/harness-gardener/SKILL.md`, procedure in the shipped
`references/audit.md` (A1 feedback, A2 history, A3 layers, A4 items). Items
are backlog-shaped proposals filed through `harness-intake`; the Hard
Boundary is unchanged. First run: report-only on DienChan (US-021 workpad).

## Missing Harness Capability

### Title

validate.sh Calls Any Repo Without .harness/quick "Harness-Only"

### Discovered While

US-021 trial `harness-gardener audit` run on `F:\Projects\DienChan`
(2026-12-12).

### Current Pain

`scripts/validate.sh quick` prints `note: no .harness/quick hook — quick =
harness-check only (harness-only repo).` whenever the hook is missing. In a
repo with application code the note states a false fact, and an agent can
read the green rung as "nothing else to check".

### Evidence

DienChan has `app/src/*.js`, 28 tracked Python scripts and 10
`scripts/check-*.mjs`, and its quick log still says "harness-only repo"
(US-021 workpad, trial report A1).

### Suggested Improvement

In `scripts/validate.sh`, replace the parenthetical with the fix: `note: no
.harness/quick hook — quick = harness-check only. Add .harness/quick (see
.harness/quick.example) once the repo has code to lint or test.` Add a
`tests/run.sh` assertion on the new text.

### Risk

Tiny (message text; the rung's exit code is unchanged).

### Status

implemented 2026-12-12 by US-022: `scripts/validate.sh` now logs `note: no
.harness/quick hook — quick = harness-check only. Add .harness/quick (see
.harness/quick.example) once the repo has code to lint or test.`, and
`case_install_fresh_and_idempotent` runs `validate.sh quick` in a fresh
install and asserts that note and the absence of "harness-only repo".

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

Consumer evidence (2026-12-13, read-only survey of MySpending, not a harness
install): the same per-feature headings, in files dated before DienChan's. So
this is one pattern proven on 2 apps, not two separate inventions. Its map sits
under an ignored path and has no history.

### Suggested Improvement

Diff against `docs/templates/`: add `feature-map.md`, an index and per-feature
skeleton that a consumer copies to `docs/product/features/`. Diff against
`docs/templates/story.md` `## Evidence`: allow links to a sibling
`US-XXX-artifacts/` folder, never required. `.harness/e2e.example` stays as it
is: the hook does not know which story is running.

### Risk

Normal.

### Status

implemented 2026-12-13 by US-023: `docs/templates/feature-map.md` and the
sibling `US-XXX-artifacts/` evidence slot.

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

implemented 2026-12-13 by US-023: both story templates match the state
machine. The optional L0 check for `PR` wording was not done; recurrence is
tracked as `stale-state-machine-copy` in the garden ledger.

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

implemented 2026-12-13 by US-024: an optional `Model/Property` row in the story
and high-risk validation templates, worded as Growth Rule item 4, and a
`pstack-routing.md` row to `create-formal-verification-skill` with a fallback.

## Missing Harness Capability

### Title

A Skipped Gate Still Reads as Passed

### Discovered While

2026-12-13 ROADMAP Phase 3 ledger review (ledger row
`skipped-gate-reads-green`, count 4).

### Current Pain

`.harness/quick` prints `skip: shellcheck not installed` and the rung still
ends `=== validate:quick passed ===`. Agents read the green rung as linted.
The 2026-12-12 fix was environmental (shellcheck on the Windows user PATH),
but a new Claude Code session does not inherit that PATH entry, so the skip
came back on the same machine.

### Evidence

Ledger row `skipped-gate-reads-green`: a false workpad claim in US-018, red
CI on `main` after US-019 (run 48585995763) and after the status-gate edges
(run 48819188280). Then on 2026-12-13, a fresh session printed `skip:` and
`passed`. With the winget folder prepended to `PATH` by hand, the same hook
printed `ok: shellcheck: shell gates clean`.

### Suggested Improvement

Make the skip visible in the repo and keep the skip path for machines
without shellcheck. Options for the story to choose from: `.harness/quick`
also looks for shellcheck in the winget package folder; `validate.sh` ends
with `passed with N skipped gate(s)` instead of `passed`; or a
`HARNESS_REQUIRE_SHELLCHECK=1` setting turns the skip into a failure.

### Risk

Normal (changes a validation rung's output or a gate's lookup; it does not
weaken any requirement).

### Status

done (US-025, pushed `c6a6a4f..49d4d2f` on 2026-12-14: `scripts/validate.sh` ends a passing rung with "passed with N skipped check(s)" and names each `skip:` line; ledger row `skipped-gate-reads-green` promoted-L0)

## Missing Harness Capability

### Title

Story Templates Name a Workpad File That new-story.sh Does Not Create

### Discovered While

The 2026-12-14 garden sweep after US-025 (ledger row
`template-workpad-path-wrong`).

### Current Pain

`scripts/new-story.sh` creates the workpad at scaffold time as
`docs/stories/<ID>-<slug>.workpad.md` (high-risk: `<ID>-<slug>/workpad.md`).
The templates it copies name a different file, `US-XXX.workpad.md` (high-risk:
`US-XXX/workpad.md`), and say the agent creates it at `todo → in_progress`.
The generator substitutes only `US-XXX`, so every new packet starts with a
path that does not exist, and agents fix it by hand.

### Evidence

- Ledger row `template-workpad-path-wrong`: count 9, Rule of Three met.
- 9 packets still say `agent creates US-0NN.workpad.md` (US-002..005,
  US-019..022, US-025); US-020, US-021, US-022 and US-025 hand-fixed their
  `## Workpad` path.
- `grep -rn 'US-XXX\.workpad\|US-XXX/workpad'` hits
  `docs/templates/story.md` (state-machine comment and `## Workpad`),
  `docs/templates/high-risk-story/execplan.md` (same two places),
  `.claude/skills/harness-git-pull/SKILL.md` (Inputs) and `README.md`.
- `docs/HARNESS.md` state-machine table says the agent *creates* the workpad
  at `todo → in_progress`, but `new-story.sh` already created it.

### Suggested Improvement

A Structure fix (Growth Rule rung 1): `new-story.sh` substitutes the real
workpad path before the generic `US-XXX` substitution, so the wrong name
cannot be produced. A `tests/run.sh` case scaffolds a normal and a high-risk
story and asserts the packet names the workpad file that exists. Align the
skill, README and HARNESS.md wording with what the generator does. Old
packets stay as history (human decision 2026-12-14).

### Risk

Normal (shipped generator and templates change; the generator has no test).

### Status

done (US-026, pushed `7d3b5d0..1bb1371` on 2026-12-14: `scripts/new-story.sh` writes the real `<ID>-<slug>` story paths into the files it scaffolds; `tests/run.sh` case `new_story_paths`; ledger row `template-workpad-path-wrong` promoted-structure)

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

done (US-027, pushed `dd9b4fd..b527281` on 2026-12-14: `scripts/harness-check.sh` reads every packet and workpad in one awk pass and uses builtins for claims, manifest membership, citation numbers and one `wc` for skill budgets (22.4 s → 1.9 s on this repo, output identical); new case `harness_check_packet_rules`; default `TESTS_JOBS` 8 (D1). `validate.sh quick` 4m26s → 1m25s with shellcheck, 42 cases; Linux CI run 49237012129 green)

## Missing Harness Capability

### Title

Installer Cannot Update Managed Files Without Overwriting Seeds

### Discovered While

US-023 (independent review).

### Current Pain

`install-harness.sh --merge` keeps every existing file, so a re-run adds a new
template but not the changes to `docs/templates/story.md` or other managed files
that point to it. `--force` delivers them but also overwrites the seeded
`TEST_MATRIX.md`, `HARNESS_BACKLOG.md` and `GARDEN_LEDGER.md` (with a backup).

### Suggested Improvement

An update mode in `scripts/install-harness.sh` that refreshes managed files and
keeps seeded and consumer-owned ones.

### Risk

Normal (installer behavior, existing installs).

### Status

done (US-028, pushed `485f0f6..1e3bfbb` on 2026-12-14: `install-harness.sh --update` backs up and replaces each managed file that differs from the source (CRs ignored), keeps every existing seed, creates a missing one, and refuses a target without `docs/HARNESS.md`; `docs/ARCHITECTURE.md`, `docs/stories/README.md` and `docs/stories/backlog.md` became seeds. New cases `install_update_keeps_seeds` (local and `file://` source) and `install_update_needs_install`; mutations M1–M4 killed; 44 cases green; Linux CI run 49249296255 green. Independent rerun by `harness-supervise` reproduced AC1–AC5, including two `--update` runs in a row both `updated: 0`.)

## Missing Harness Capability

### Title

ADOPTION.md Says the Installer Overwrites CLAUDE.md

### Discovered While

US-028 (documenting `--update` in `docs/ADOPTION.md`).

### Current Pain

The brownfield conflict table says "`CLAUDE.md` exists | High — harness will
overwrite it | Back it up first". Since Decision 0007 the installer merges
`CLAUDE.md` by marker in every mode and never overwrites it; Step 2 also
describes `--override` as replacing protected files wholesale. A consumer
reading it takes needless manual steps.

### Evidence

`merge_claude_md()` in `scripts/install-harness.sh`; case
`install_merge_keeps_own_content` proves content outside the managed block
is kept.

### Suggested Improvement

Rewrite the conflict table and Steps 2–3 of Part 2 to match the installer.

### Risk

Tiny (docs only).

### Status

done (tiny lane, 2026-12-14: `docs/ADOPTION.md` Part 2 conflict table and Steps 2-3 now say `CLAUDE.md` is merged by marker under every flag, and that `--override` backs up and replaces only existing harness files, seeds included, pointing upgrades to `--update`.)

## Missing Harness Capability

### Title

Seed List Is Copied Into Three Docs

### Discovered While

`harness-gardener diff 485f0f6..ae6ad92` (US-028 story close).

### Current Pain

The manifest marks seeds by structure (`src:dst`), and `--update` keeps
exactly those. The six seed paths are also written out by hand in three
places: `scripts/install-harness.sh` `--help`, `docs/ADOPTION.md` "Upgrading
an Existing Install", and the `README.md` overlay diagram. Adding a seed means
three hand edits; a missed one tells consumers a file is kept, or replaced,
when it is not.

### Evidence

`docs/GARDEN_LEDGER.md` row `manifest-list-in-prose`, count 3 (three files,
one sweep), also raised by `harness-supervise` for US-028. All three copies
match the manifest at `ae6ad92`; this is promotion by Rule of Three, not by a
defect that shipped.

### Suggested Improvement

Structure first: keep the list only in `docs/ADOPTION.md`; `--help` and the
README diagram say "seeds (the `src:dst` manifest entries; see
docs/ADOPTION.md)". Then an L0 rule in `scripts/harness-check.sh`: every
seed target in the manifest heredoc appears in that ADOPTION.md list and the
list names no other path, with a `tests/run.sh` case.

### Risk

Normal (shipped check and installer help text).

### Status

done (US-029, pushed `e433228..bc78957` on 2026-12-14: the seeds are named once, in a ```` ```seeds ```` block in `docs/ADOPTION.md`; `--help` and README point there; `scripts/harness-check.sh` fails when the block and the manifest `src:dst` targets differ either way or the block is missing. New case `seed_list_matches_manifest`; mutations killed (CR strip on Linux); 45 cases green; Linux CI run 49277112545 green. Independent rerun by `harness-supervise` found no defect.)

## Missing Harness Capability

### Title

Quick Gate Is Back Near 2m00s After the Update-Mode Cases

### Discovered While

US-028 (installer update mode).

### Current Pain

US-027 brought `validate.sh quick` to 1m25s against a 2m00s target. US-028
added two install cases; the longest, `install_update_keeps_seeds`, takes
~31 s alone (three installer runs, one over `file://`). The rung now takes
about 1m51s, 9 s under the target.

### Evidence

2026-12-14, same machine, shellcheck on `PATH`: `83410d0` (before US-028)
real 1m35.6s, sys 3m19.7s; with US-028 real 1m50.7s and 1m53.3s, sys
3m55s and 3m46s. Starting the longest case first changed nothing, so the
cost is MSYS process creation across all 8 jobs, not one late tail.

### Suggested Improvement

The hot spots deferred from US-027: the `deviation_scan_*` cases (~19 s each,
run the shipped `.harness/deviation-scan.example`, so a fix helps consumers
too) and the installer (`install_*` cases, ~14 s per run). Same technique as
US-027: fewer forks, differential run, a mutation per rewritten rule.

### Risk

Normal (shipped scripts, behavior must stay identical).

### Status

done (US-030, pushed `c0daff7..d678ec0` on 2026-12-14: `.harness/deviation-scan.example` and `scripts/install-harness.sh` cut forks with identical behavior (41 + 17 differential scenarios, mutations 18/18 and 8/8 killed); `validate.sh quick` 1m35.0s → about 1m24s under the same load, 45 cases; Linux CI run 49321085788 green. Independent rerun by `harness-supervise` found no defect.)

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

done (US-031, pushed `6c3df50..74c9c75` on 2026-12-15: `scripts/story-worktree.sh` and the `harness-git-worktree` skill give each story its own worktree and `story/*` branch, landed on main by fast-forward; 9 cases, 27/27 mutations killed, Linux CI run 49570071505 green. Autonomous task pickup is not part of it)

## Missing Harness Capability

### Title

Installed Scripts Break Across Windows and Linux

### Discovered While

2026-12-15 platform check before the consumer rollout (ROADMAP Phase 6).

### Current Pain

The installer sets no line-ending rules, and nothing notices a hook committed
without its exec bit. A repo set up on Windows passes its gate there and fails
in a Linux or WSL checkout.

### Evidence

Both reproduced with a temporary install: a CRLF checkout stops Linux bash with
`set: pipefail: invalid option name`, and a hook stored as `100644` stops
`validate.sh` in a Linux clone with `exists but is not executable`. In
consumers: JustMessenger tracks `.harness/quick` and `.harness/platform` as
`100644`, and had to add its own LF rule with a comment naming this problem.

### Suggested Improvement

Merge a managed block of LF rules into the target's `.gitattributes`, and make
`harness-check.sh` fail a tracked rung hook without the exec bit.

### Risk

Normal: touches the installer and adds one check.

### Status

done (US-033, pushed `fdfa316..f8e847f` on 2026-12-16: the installer keeps a managed block of LF rules in the target's `.gitattributes`, and `harness-check.sh` fails a rung hook tracked without its exec bit; 61 cases, 46/46 mutations killed, Linux CI run 49698287630 green)

## Missing Harness Capability

### Title

Queryable Deviation Log Across Stories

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

### Evidence

Deviations are spread over dozens of workpads in three kinds of location, and
the only way to list them is an ad hoc `grep`, which also returns the template
entry that each workpad holds inside an HTML comment.

### Suggested Improvement

A read-only bash script that lists every deviation from all workpads, filtered
by story, status and invariant (human decision, 2026-12-14: no `harness-cli`,
no new language). Retitled on 2026-12-15 from "Mechanical Plan-Deviation
Enforcement via `harness-cli`". The gates that title asked for already exist:
`harness-check.sh` fails an open deviation on a `done` story, and
`deviation-scan` catches undeclared files and markers.

### Risk

Normal: a new shipped script that only reads.

### Status

done (US-032, pushed `03c60f0..f7e10c8` on 2026-12-16: `scripts/deviations.sh` lists every deviation, filtered by story, status and invariant, and warns about the ones it cannot read; 16 cases, 100/100 mutations killed, Linux CI run 49699905103 green)

## Missing Harness Capability

### Title

Worktree Remove Can Delete Files Outside the Worktree

### Discovered While

2026-12-15 independent review of the final US-031 version.

### Current Pain

`story-worktree.sh remove` deletes through NTFS junctions and takes nested
worktrees with it, and reports success.

### Evidence

Reproduced twice in throwaway repos: with `node_modules` in the worktree
junctioned to the main tree's, `remove` printed `removed:` with exit 0 and the
main tree's folder was empty. Four related gaps are listed in the US-034
overview.

### Suggested Improvement

Refuse or unlink before deleting, with one test case per gap.

### Risk

High-risk: data loss is a hard gate.

### Status

done (US-034, pushed `06fff9a..8893fe4` on 2026-12-16: `remove` unlinks junctions before deleting, refuses nested worktrees, other repositories and work that git keeps outside `git status`, and names ignored paths; 11 new cases, Linux CI run 49704346802 green. Cases left out are in "Story Worktree Script Edge Cases Left After US-034")

## Missing Harness Capability

### Title

Nothing Says What Proof Fits Which Kind of Change

### Discovered While

The DienChan baseline audit, 2026-12-16.

### Current Pain

The story template leaves the Validation table empty, and `harness-supervise` reruns
what the story lists without asking whether it is the right kind of proof.

### Evidence

DienChan E02 US-023 closed as "independently verified correct". Its closing check
read the tables that had produced the positions, and a separate check that had found
the error was not followed up; two days later US-026 corrected 169 records. E04 US-003
and US-004 were closed on web proof although the app ships as an APK.

### Suggested Improvement

US-036: one shared reference, a template link and a supervise step.

### Risk

Normal.

### Status

done (US-036, pushed `b77b517..346c8ba` on 2026-12-16: `docs/EVIDENCE.md`, a line in both story templates and a step in `harness-supervise`; two fresh agents told a well proven story from a poorly proven one; Linux CI run 49743306976 green)

## Missing Harness Capability

### Title

Audit Does Not Ask Where Mistakes Came From or What an Agent Can Observe

### Discovered While

The DienChan baseline audit and driver cold start, 2026-12-16.

### Current Pain

`harness-gardener audit` groups past fixes by the surface they repair, not by what
they were copied from. It times the rungs but never establishes that an agent can
start the app and see a changed behavior, or that any check notices a regression.

### Evidence

Six past DienChan fixes were undone one at a time: `quick` caught 0, checks that
are in no rung caught 5, and nothing caught `be71a2a` (markers 5 px off). The test
server of `419380f` was copied into 8 more files. The driver cold start stopped at
an APK that a fresh clone does not have. None of this was asked for by the audit.

### Suggested Improvement

US-035: origin of each mistake, start from the docs alone, undo past fixes.

### Risk

Normal.

### Status

done (US-035, pushed `54c793a..c701e1b` on 2026-12-16: origin of past mistakes, a start from the docs alone, past fixes put back, proof of done stories; a fresh agent audited a DienChan copy with it; Linux CI run 49746860254 green)

## Missing Harness Capability

### Title

A Story Record Error Hides All Project Checks in Quick

### Discovered While

Updating DienChan, 2026-12-16.

### Current Pain

`validate.sh quick` stops at the first `harness-check.sh` failure, so the project's
own `.harness/quick` does not run.

### Evidence

One closed story without evidence (E08 US-002) stopped the DienChan gate after 2 s;
its eight app checks ran only when started by hand.

### Suggested Improvement

Run both, report both, and exit 1 when either fails.

### Risk

Normal. The rung stays as strict.

### Status

done (US-039, pushed `438a17a..6396dd7` on 2026-12-16; Linux CI run 49839063489 green)

## Missing Harness Capability

### Title

Installer Update Does Not Say Which Replaced Files Had Local Edits

### Discovered While

Updating DienChan, JustMessenger and LeanGoes-Dict, 2026-12-16.

### Current Pain

`install-harness.sh --update` replaces managed files and keeps a backup, but reports
a file with project edits like any other. The edits drop out of use silently. The
backup folder is also not ignored by git, so `git add -A` stages it, and a retired
file such as the `harness-git-land` skill stays installed without a word.

### Evidence

DienChan had about 140 lines of its own rules in `harness-supervise` and edits in
three more files; JustMessenger had project notes in two managed READMEs. All three
update agents found them only by hashing each backup against this repo's history.

### Suggested Improvement

Compare each file to be replaced with the version last installed (record the hashes
at install time) and list the ones that differ, in `--dry-run` too. Ignore
`.harness-backup/`. Name retired files that are still present. Say that a run without
a terminal needs `--yes`, also for `--dry-run`.

### Risk

Normal.

### Status

done (US-040, pushed `aafb841..7439256` on 2026-12-17; Linux CI run 50070470850 green. It compares with the git history of the harness, not with hashes recorded at install time)

## Missing Harness Capability

### Title

Open-Deviation Gate Matches Text, Not Entries

### Discovered While

Closing US-032, 2026-12-16.

### Current Pain

`scripts/harness-check.sh` looks for the exact text `(status: open)` anywhere in
a workpad. It fails on an example quoted in the Notes, and passes a real open
deviation written any other way.

### Evidence

`fa6998d` turned CI red because the US-032 Notes quoted that text; no deviation
was open. In the other direction, the US-032 reviewer found the form
`(status: open, lead decision ...)` in DienChan's history, which the gate passes.

### Suggested Improvement

Read deviation entries the way `scripts/deviations.sh` does, so that the gate and
the report agree. This must not let anything through that fails today, except
text that is not an entry.

### Risk

Normal: changes what a gate accepts.

### Status

done (US-041, pushed `cc65137..46f161d` on 2026-12-17; Linux CI run 50082314331 green)

## Missing Harness Capability

### Title

Update Dry Run Always Lists CLAUDE.md as Merged

### Discovered While

The overlay update of the three consumers to `cc65137`, 2026-12-17.

### Current Pain

`install-harness.sh --update --dry-run` prints `merge    CLAUDE.md` and counts it as
updated whenever the file has a managed block, without comparing the block. The real
run compares bytes, so a block that differs only in line endings is "merged" too. The
reader looks for a `CLAUDE.md` change that is not there.

### Evidence

JustMessenger: the dry run said `updated: 9`, the real run `updated: 8` and skipped
`CLAUDE.md`. DienChan and LeanGoes-Dict: the real run merged `CLAUDE.md` and wrote a
backup, but only CRLF became LF, and git showed no change.

### Suggested Improvement

Build the merged file in the dry run too, and compare with `same_ignoring_cr`, as the
other managed files do.

### Risk

Tiny: output and one needless backup; no content is at stake.

### Status

done (tiny lane, 2026-12-17, no packet): the dry run builds the merged file and both modes
ignore line endings; case `install_update_current_claude_block`, red first

## Missing Harness Capability

### Title

A Test Case Missing From ALL_CASES Never Runs

### Discovered While

US-041, 2026-12-17.

### Current Pain

`tests/run.sh` runs the hand-written list `ALL_CASES`. A `case_*` function that is not
in it is skipped without a word in the full gate, while `TESTS_ONLY` runs it.

### Evidence

The three US-041 cases passed with `TESTS_ONLY`, and the full gate said "all 100
case(s) passed" without them. Only the unchanged count gave it away.

### Suggested Improvement

Fail the run when a `case_*` function (`declare -F`) is not in `ALL_CASES`.

### Risk

Tiny: repo-local test runner.

### Status

done (tiny lane, 2026-12-17, no packet): a full run of `tests/run.sh` stops with exit 2 and
names each unlisted `case_*`. Proved by hand on a copy with two such functions: a case
would run the whole suite inside itself if the check broke

## Missing Harness Capability

### Title

Gate Messages No Test Ever Triggers

### Discovered While

Review of the ledger row `gate-rule-no-case` (count 3), 2026-12-16.

### Current Pain

A gate rule without a case can stop working and the suite stays green. Until now only
a mutation run found such rules.

### Evidence

A line trace of `tests/run.sh` (92 cases) over the gate scripts: 46 of 113 messages
that report a problem never fire. `harness-check.sh` 5 of 26 (a missing decision
record, a manifest entry without a file, two matrix shape rules, the `CLAUDE.md`
budget), `validate.sh` 5 of 7 (no rung, unknown rung, `harness-check` failed, `quick`
hook failed, rung not configured), `new-story.sh` 6 of 6, `story-worktree.sh` 9 of 45,
`install-harness.sh` 17 of 19, `.harness/deviation-scan.example` 4 of 10. US-038 since
added a case for "`harness-check` failed". US-039 added cases for
the other four of `validate.sh`. `secret-scan.sh`, `commit-lint.sh` and
`deviations.sh` print their errors another way and were not counted.

Limit: it finds messages, not rules inside a message. Most of the nine rules of US-030
would still need a mutation.

### Suggested Improvement

1. Cases for the messages that keep a rung honest: the rest of `validate.sh` and of
   `harness-check.sh`, then `deviation-scan`.
2. A mode of `tests/run.sh` that traces the gate scripts (`BASH_ENV` with
   `BASH_XTRACEFD`) and fails when a message neither fires nor is on a short list of
   accepted ones (a failed download, a folder without write access).

### Risk

Normal: tests only, no gate changes.

### Status

done (US-043, pushed `0a8c09d..bc25a83` on 2026-12-23; Linux CI run 51248456999 green; 43 messages got a case, 6 are listed with their reason, and every full run of `tests/run.sh` checks it)

## Missing Harness Capability

### Title

Two Story Packets Can Carry the Same ID

### Discovered While

US-043, 2026-12-23. Another session pushed `US-042-scout-enrich-hook` while this story,
then numbered US-042, was in `human_review`. It was renumbered before the merge.

### Current Pain

Branches, workpads, matrix rows, archive lines and commit subjects name a story by its
ID. Two packets with one ID mix those records, and nothing says so.

### Evidence

`scripts/harness-check.sh` at `0a8c09d` with both `US-042-*` packets in
`docs/stories/`: "43 story packet(s) validated, no violations".

### Suggested Improvement

`harness-check.sh` fails when two packets share an ID within the same scope (top level,
or one epic; "Story IDs Are Unique Only Within an Epic" set the scope), and
`new-story.sh` refuses an ID that a packet already uses.

### Risk

Normal: a new L0 rule; a consumer that already holds a duplicate goes red.

### Status

done (US-044, pushed `8a24ca5..d973e7d` on 2026-12-23; Linux CI run 51283945925 green; `harness-check.sh` fails on a second packet with one ID in one scope, and `new-story.sh` refuses a used ID in either lane)

## Missing Harness Capability

### Title

CI Does Not Run The Scout Enrichment Cases

### Discovered While

US-042, 2026-12-23.

### Current Pain

`.github/workflows/quick.yml` runs the quick rung on `ubuntu-latest` without
`tree-sitter-language-pack`, so nine of the ten `scout_enrich_*` cases report
`n/a` there. A change that breaks enrichment is caught only on a machine that has the
pack.

### Evidence

US-042: without the pack nine cases report `n/a` on Linux, and the rung ends "passed
with N skipped check(s)". With the pack and its grammars all ten pass on Windows and in WSL Debian,
so CI could run them.

### Suggested Improvement

`.github/workflows/quick.yml`: install a pinned `tree-sitter-language-pack` and
download its grammars (`scripts/scout-enrich.py --download-grammars`) before the
rung. The price per run is a PyPI package and about 25 MB from GitHub, or a cache.

### Risk

Normal. Consumers that use `--with-scout` depend on the enrichment.

### Status

done (US-047, pushed `5603409..61aecbc` on 2026-12-23; Linux CI run 51359838015 green with every scout case run; CI is red when one is skipped)

## Missing Harness Capability

### Title

Evidence Rules Do Not Say Where Faked Data May Come From

### Discovered While

The same review: "Mock drift" in `tdd`, mattpocock/skills at `6634aff`.

### Current Pain

`docs/EVIDENCE.md` rejects tests with every dependency faked, but does not say
what a justified fake must be based on. A fake written from the author's own
reading passes against behavior that the real dependency may not have.

### Evidence

US-042, 2026-12-22: supervise rejected the story because its hook payloads were
hand-written and proved only that the script agreed with its author. Payloads from
real sessions replaced them. Recorded on that story's branch.

### Suggested Improvement

`docs/EVIDENCE.md`, rule 1: a faked response comes from a recorded real one, the
dependency's documentation or types, or a contract test. List every edit made to a
recorded one next to it.

### Risk

Tiny: one rule in one document.

### Status

done (tiny lane, no story; commits f44d580 and 31135e2, landed on main 2026-12-24, pushed c8743f3..4821035)

## Missing Harness Capability

### Title

Rule Ablation Does Not Check That the Rule Was Read

### Discovered While

The same review: `/no-prose` and the Eval playbook in pstack `0.15.51`.

### Current Pain

`harness-gardener/references/ablation.md` scores the clones only. If an agent in the
`with` arm never opened the rule, or one in the `without` arm found it elsewhere,
the result says nothing about the rule, and nothing shows that this happened.

### Evidence

Read from `ablation.md` on 2026-12-22: it does not mention transcripts. Whether the
US-037 runs were affected is unknown.

### Suggested Improvement

`.claude/skills/harness-gardener/references/ablation.md` step 4: read from each
transcript which files were opened, and flag a rule that was not read or was read
in the wrong arm. Report the totals over all runs before leaving any out.

### Risk

Tiny: one reference file.

### Status

done (tiny lane, no story; commits f44d580 and 31135e2, landed on main 2026-12-24, pushed c8743f3..4821035)

## Missing Harness Capability

### Title

Supervise Does Not Compare the Diff With the Acceptance Criteria

### Discovered While

2026-12-22 review of the reference repositories (`README.md` → "Tracked
Versions"): `code-review` in mattpocock/skills at `6634aff`.

### Current Pain

`harness-supervise` checks declared files, deviations, reruns and evidence. No
step asks whether the diff does what the story asked. A criterion that is
missing, implemented wrongly, or joined by behavior nobody asked for is found
only if the reviewer happens to notice it.

### Evidence

Read from `.claude/skills/harness-supervise/SKILL.md` on 2026-12-22: the words
"acceptance criteria" do not occur in it. No shipped defect has been traced to
this gap yet.

### Suggested Improvement

`.claude/skills/harness-supervise/SKILL.md`: add a step that reads the diff
against the Product Contract and each criterion and reports three lists: missing
or partial, wrong, and not asked for. Quote the criterion for each finding.

### Risk

Normal: it adds a check and removes none.

### Status

done (US-050, pushed c8743f3..4821035 on 2026-12-24; CI run 51578039801 green)

## Missing Harness Capability

### Title

Intake Does Not Settle Open Decisions Before the Story Is Written

### Discovered While

The same review: `grilling` in mattpocock/skills at `6634aff`.

### Current Pain

`docs/FEATURE_INTAKE.md` asks for confirmation of an ambiguous direction only in
the high-risk lane. In the normal lane an agent can write a packet on a silent
assumption, and the human first sees it at review.

### Evidence

Read from `docs/FEATURE_INTAKE.md` and `harness-intake` on 2026-12-22. No rework
has been traced to it yet; before starting, look for one in the workpads.

### Suggested Improvement

`.claude/skills/harness-intake/SKILL.md` Step 4: before proposing a packet, list
the decisions still open. Look up facts instead of asking for them. Ask the human
only the decisions whose prerequisites are settled, in one numbered round, each
with a recommended answer; repeat until none is open. Skip it when none is.

### Risk

Normal. It becomes L3 if it changes a lane or a gate instead of adding questions.

### Status

done (US-051, pushed c8743f3..4821035 on 2026-12-24; CI run 51578039801 green)

## Missing Harness Capability

### Title

Skill Frontmatter Is Not Checked

### Discovered While

The same review: `scripts/check-frontmatter.mjs` in mattpocock/skills at `6634aff`.

### Current Pain

A `SKILL.md` with broken frontmatter, or without `name` or `description`, may not
load, and no gate says so here or in a consumer repository.

### Evidence

`scripts/harness-check.sh` contains no frontmatter rule (searched 2026-12-22).
Not observed here: all 12 skills open with a frontmatter block today.

### Suggested Improvement

`scripts/harness-check.sh`: fail when a `SKILL.md` has no closed frontmatter block,
or its `name` or `description` is missing or empty, or `name` differs from the
folder. Add a `tests/run.sh` case. Full YAML parsing would need a dependency, so
leave it out and say so.

### Risk

Tiny to normal: one check, no new file.

### Status

done (US-049, pushed 96f270b..0151936 on 2026-12-24; CI run 51580133801 green)

## Missing Harness Capability

### Title

Hook Exec-Bit Check Misses a Symlinked Hook and a Pre-Commit Run

### Discovered While

US-033 supervise, 2026-12-15 (findings F5 and F6).

### Current Pain

`scripts/harness-check.sh` fails a rung hook that git tracks without its exec
bit. In two rare setups it passes instead, without a warning, and the hook
still fails in a Linux checkout.

### Evidence

Both reproduced by the US-033 reviewer. F5: `.harness/quick` is a symlink to a
file tracked as `100644`; the check passes, because it reads the mode of the
link (`120000`) only, and `validate.sh` fails in the Linux clone. F6: the
harness is in a subfolder of a linked worktree, and `harness-check.sh` runs from
a pre-commit hook; git exports `GIT_DIR` there, so `git ls-files` finds no hook
and the check passes.

### Suggested Improvement

F5: for a hook tracked as `120000`, check the mode of the file it points to. F6:
find the hooks from the top of the worktree, or clear the exported `GIT_DIR`
without losing the index of the commit in progress. Add a case for each.

### Risk

Tiny to normal: one check, no new file.

### Status

done (US-049, pushed 96f270b..0151936 on 2026-12-24; CI run 51580133801 green)

## Missing Harness Capability

### Title

A Story Cannot Say Which Stories Block It

### Discovered While

The same review: `to-tickets` in mattpocock/skills at `6634aff`.

### Current Pain

Each story has its own worktree, so several can run at once, but no packet field
says which must land first. The order lives in `docs/ROADMAP.md` prose or in the
chat.

### Evidence

`docs/templates/story.md` has no such field (read 2026-12-22). The backlog item for
the rest of the Scout group, on the US-042 branch, orders its three stories in
prose. No conflict caused by a wrong order has been recorded yet.

### Suggested Improvement

`docs/templates/story.md` and the high-risk `execplan.md`: an optional
`## Blocked By` section with story IDs. Optionally, `scripts/story-worktree.sh start`
refuses a story whose blockers are not `done`. Old packets without the section
stay valid.

## Missing Harness Capability

### Title

Scout Enrichment Has No Skill

### Discovered While

US-042, which ported SWELSP's grep-enrichment hook to `scripts/scout-enrich.py`,
2026-12-22.

### Current Pain

US-046 ships the hook with `install-harness.sh --with-scout`. No skill tells an agent
or a subagent that the enrichment exists, so they may still read whole files.

### Evidence

`docs/GARDEN_LEDGER.md` → `manifest-list-in-prose` (count 4): the existing manifest
drift check only covers shipped skill directories, so a new file under `scripts/`
is caught by nothing. `scripts/scout-enrich.py` was the case that found it.

US-048 measured the skill text first (2026-12-23, 16 Sonnet runs in a `--with-scout`
clone of DienChan, `docs/stories/US-048-artifacts/results.md`). With the hook alone the
agent was right 8 of 8 times and read 20 lines in all; with the text, 8 of 8 and 0
lines, 24% lower cost, fewer searches and turns. By the rule committed before the runs
the text helps; in absolute terms the gain is small, because the hook already does
most of the work.

### Suggested Improvement

`.claude/skills/harness-scout/SKILL.md` — the Explore-subagent dispatch
contract, with a preamble that tells the subagent the enrichment exists so it
can rely on enclosing-symbol context instead of re-reading whole files. Measure
first whether the text helps: the steps are in `docs/ROADMAP.md`, 6e.

Also worth doing: extend the manifest drift check so every file in
`scripts/` must be in the manifest or on an explicit exclusion list, so the next
script cannot go unshipped unnoticed.

### Risk

Normal.

### Status

done (US-052, pushed 021f212..26e5384 on 2026-12-24; CI run 51587769705 green)

## Missing Harness Capability

### Title

done (US-055, pushed fd9f1e9..edce05d on 2026-12-24: `.claude/skills/harness-scout/SKILL.md` in the main manifest; two runs without the hook, both right, `docs/stories/US-055-artifacts/results.md`). The `scripts/` manifest check under "Also worth doing" is its own item now: "A New Script Can Go Unshipped Unnoticed".

## Missing Harness Capability

### Title

A Gate Fix Hint Names a Transition the State Machine Does Not Have

### Discovered While

The US-050 cold start, control run, 2026-12-24.

### Current Pain

An agent that follows the hint makes a status change the harness does not allow.

### Evidence

`scripts/harness-check.sh`, the `human_review|merging` arm of the Pending Evidence
rule (line 222), tells the agent to "move the story back to in_progress".
`docs/HARNESS.md` → `### State Machine` has no such transition: `merging` leaves
only to `done` or `blocked`.

### Suggested Improvement

`scripts/harness-check.sh`: give each status in that arm a hint that the State
Machine allows (for `merging`, `blocked`, or rework by way of `blocked`), and add
a `tests/run.sh` case that every such fix hint names only allowed transitions.

### Risk

Normal.

### Status

done (US-056, pushed 5339efd..bed1783 on 2026-12-24, CI run 51627481991 green: every status hint in `scripts/harness-check.sh` names an allowed change; `tests/run.sh` case_status_hints_follow_state_machine reads the State Machine table). The same kind of hint in `.harness/deviation-scan.example` is its own item now: \"A Deviation-Scan Note Names No Target Status\".

## Missing Harness Capability

### Title

A New Script Can Go Unshipped Unnoticed

### Discovered While

US-042 and the backlog item "Scout Enrichment Has No Skill" (archived by US-055,
2026-12-24), which carried this as "Also worth doing".

### Current Pain

The manifest drift check covers shipped skill directories only. A new file under
`scripts/` that the manifest does not name is installed nowhere, and no check says so.

### Evidence

`docs/GARDEN_LEDGER.md` → `manifest-list-in-prose` (count 4):
`scripts/scout-enrich.py` was the case that found it.

### Suggested Improvement

Extend the manifest drift check in `scripts/harness-check.sh`: every file in
`scripts/` must be in the manifest, in `SCOUT_FILES`, or on an explicit exclusion
list.

### Risk

Normal.

### Status

done (US-057, pushed 6992305..8982ca0 on 2026-12-25, CI run 51636249716 green: `scripts/harness-check.sh` fails on a tracked file under `scripts/` that neither the manifest nor `SCOUT_FILES` installs and that is not in `local_only_scripts`; `tests/run.sh` case_manifest_script_not_shipped).

## Missing Harness Capability

### Title

Python Scripts Use the Windows Code Page for Standard Streams

### Discovered While

`harness-gardener diff fec2e8b..50b81e0` (US-048), 2026-12-24.

### Current Pain

On Windows, Python's text `stdin` and `stdout` use the code page (cp1252), not UTF-8.
A script that reads hook JSON as text, or prints a non-ASCII path or answer, breaks
or drops output there and works on Linux.

### Evidence

`docs/GARDEN_LEDGER.md` → `stdin-decoded-in-locale-codepage`, count 3:
`scripts/scout-enrich.py` stdin (US-042), `find_python` in
`scripts/install-harness.sh` stdout (US-046), and
`docs/stories/US-048-artifacts/tally.py` stdout (US-048). Each was fixed where it
was found; the shipped scripts now read bytes and write ASCII-safe JSON.

### Suggested Improvement

A `tests/run.sh` case, Windows only, that feeds each shipped Python entry point a
payload with a non-ASCII path and asserts the output, so a new script or a text-mode
read fails the quick rung on the dev machine. Optionally `PYTHONUTF8=1` in
`scripts/scout-hook.sh` as defence in depth.

### Risk

Normal.

### Status

done (US-058, pushed c42aecb..fdc061e on 2026-12-25, CI run 51641802515 green: `tests/run.sh` case_python_streams_code_page runs each shipped Python entry point on a non-ASCII path with `PYTHONUTF8=0` and `LANG=C`; no `PYTHONUTF8=1` in the hook, by human decision). That CI does not flag this case going n/a is its own item now: \"CI Does Not Flag a Python Stream Case That Went n/a\".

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

done (2026-12-25, human decision): closed without a generated manifest. The
two-way parity check of US-002 and the unshipped-script check of US-057 fail on
drift, so it can no longer go unnoticed; a generated manifest would be one more
shipped file to keep.

## Missing Harness Capability

### Title

Blocked By Parser Known Gaps

### Discovered While

US-052, 2026-12-24 (third supervise pass, D3).

### Current Pain

`scripts/story-worktree.sh start` can read or skip a line of a packet differently
from CommonMark, so in rare shapes a listed blocker is missed and the story
starts.

### Evidence

The known gaps in the Design Notes of US-052, found by reading the parser, not
seen in a real packet: fence matching takes any line opening with three backticks
or `~~~`, at any indent. A four-space-indented line of three backticks (code, not
a fence, in CommonMark), a closing line with an info string, a longer fence that
holds three backticks, or three backticks closed by `~~~` can pair up wrongly and
hide lines of a section that is read. A setext heading (`Blocked By` over `---`)
is not read as the section, and the look-alike scan does not catch it.

### Suggested Improvement

Add fixtures for these shapes and a fence rule closer to CommonMark, or accept
the gaps.

### Risk

Normal.

### Status

done (2026-12-25, human decision): the gaps are accepted, not fixed. None was
seen in a real packet. The `## Blocked By` note of `docs/templates/story.md`
names the shapes the parser does not read (US-052). Reopen if a packet hits one.

## Missing Harness Capability

### Title

Local and CI Shellcheck Versions Differ

### Discovered While

US-052 landing, 2026-12-24.

### Current Pain

The local gate can pass while the lint of Linux CI fails, so the failure shows
only after the push to `main`.

### Evidence

`bash scripts/validate.sh quick` passed on `5931a6d` with local shellcheck 0.12.0.
Linux CI run 51586879375 then failed on SC2030/SC2031 (`status_on_main` set
`WANT` inside a subshell), which 0.12.0 does not flag; shellcheck 0.9.0 flags
them too. Fixed in `26e5384` (CI run 51587769705 green).

### Suggested Improvement

Pin one shellcheck version: CI downloads a pinned release, and the README or the
installer names it for local use.

### Risk

Normal.

### Status

implemented (US-059, 2026-12-25)

## Missing Harness Capability

### Title

CI Does Not Flag a Python Stream Case That Went n/a

### Discovered While

US-058 supervise, 2026-12-25.

### Current Pain

`.github/workflows/` fails the run when a `scout_` case prints `n/a` (the tree-sitter
pack or its grammars are missing), but `case_python_streams_code_page` (US-058) is not
named `scout_*`, so if it went `n/a` on CI the run would stay green with no Linux proof.

### Evidence

US-058 supervise report: the workflow greps `n/a: scout_` only.

### Suggested Improvement

Grep the case names that need the pack from one list, or rename the case with the
`scout_` prefix; prove it with a CI run where the pack install is skipped.

### Risk

Normal.

### Status

implemented (US-059, 2026-12-25)

## Missing Harness Capability

### Title

A Pipe Under pipefail Reports the Writer's SIGPIPE

### Discovered While

`harness-gardener diff fec2e8b..50b81e0` (US-048), 2026-12-24.

### Current Pain

Under `set -o pipefail`, a pipeline whose reader exits before reading all its input
fails with the writer's 141 even when the reader, the command that matters, exited 0.
Whether the writer is still writing depends on load, so the failure is flaky.

### Evidence

`docs/GARDEN_LEDGER.md` → `pipefail-head-sigpipe`, count 2: `scripts/commit-lint.sh`
(US-034 reviewer, 8 of 15,000 runs on WSL) and the `scout_run` helpers in
`tests/run.sh` (US-048 push gate red once on Git Bash, fixed in `0c86ca3`).

### Suggested Improvement

Structure first: one `tests/run.sh` helper that runs `<writer> | <command>` and sets
`RC` to the command's status only (`PIPESTATUS`, or `set +o pipefail` in its
subshell), used by every case that pipes into the program under test. Then an L0
grep in the quick rung for a new `| "$p"`-style pipe in a case that bypasses it, if
one can be written without false hits.

### Risk

Normal: test harness only.

### Status

implemented (US-060, 2026-12-25)

## Missing Harness Capability

### Title

Evidence-Stale Warning Is Blind Under GIT_DIR

### Discovered While

US-049, 2026-12-24.

### Current Pain

The `warn: evidence:` check of `scripts/harness-check.sh` can read the repository
wrongly when the harness is in a subfolder of a linked worktree and the check
runs from a pre-commit hook. It only warns, so no gate result changes, but a
stale presented story can go unreported.

### Evidence

US-049 reproduced git's hook environment (workpad Notes, git 2.47.1.windows.1): a
pre-commit hook of a linked worktree gets an absolute `GIT_DIR`, and git then
takes the current folder for the top of the worktree. The hook exec-bit check
unsets `GIT_DIR` for that reason; `ev_git`, which the evidence check uses, does
not. The missed warning itself was seen in the code, not reproduced.

### Suggested Improvement

`scripts/harness-check.sh`: give `ev_git` the same environment as `hook_git`
(`GIT_DIR` and `GIT_WORK_TREE` unset when git finds the repository without them,
`GIT_INDEX_FILE` kept). Add a `tests/run.sh` case with a real pre-commit hook of a
linked worktree, red before the change.

### Risk

Tiny to normal: one check, no new file.

### Status

implemented (US-061, 2026-12-25)

## Missing Harness Capability

### Title

A Deviation-Scan Note Names No Target Status

### Discovered While

US-056 supervise, 2026-12-24.

### Current Pain

`.harness/deviation-scan.example` (about line 128) tells the agent to "move all but
one out of in_progress" when several stories are in progress. It names no target,
so an agent can move a story back to `todo`, which the State Machine does not allow
(from `in_progress` only `human_review` or `blocked`).

### Evidence

US-056 supervise report: the new `case_status_hints_follow_state_machine` scans only
`viol`/`warn` lines of `scripts/harness-check.sh`, so it does not see this `note`.

### Suggested Improvement

Name the target (`blocked`) in the note, and widen the US-056 case to the `note`
lines of `.harness/deviation-scan.example` and the "Set Status to" line of
`scripts/new-story.sh`.

### Risk

Normal.

### Status

implemented (US-062, 2026-12-25)

## Missing Harness Capability

### Title

Skills Do Not Say How to Run Without Subagents or Hooks

### Discovered While

Comparing the harness with pbakaus/impeccable (`dfc1d23`, 2026-12-25), which installs
into about 19 agent tools and, where a tool has no hooks or subagents, runs the agent
roles inline from a `reference/degraded/` folder.

### Current Pain

`harness-supervise` needs a fresh agent with no shared context, and `harness-scout`
hands work to an Explore subagent. Only `harness-scout`, `principle-default-posture`
and the pstack routing reference mention a fallback. In a tool without subagents
(or without Claude Code hooks for `scout-hook.sh`), an agent has no written way to
keep the independence `harness-supervise` depends on.

### Evidence

`grep -rln -i 'fallback|without subagent|no subagent' .claude/skills`, 2026-12-25:
three files. The harness has not yet been installed into a non-Claude-Code agent, so
the pain is expected, not observed.

### Suggested Improvement

Before the first install into another agent tool, add a short "Without subagents"
section to each skill that spawns one, saying what to do instead and what assurance
is lost (for `harness-supervise`: the rerun is no longer independent, so say so in
the report).

### Risk

Normal.

### Status

implemented (US-070, 2026-12-25)

## Missing Harness Capability

### Title

Intake Gaps Seen in the US-051 Cold Starts

### Discovered While

The US-051 cold starts, 2026-12-24.

### Current Pain

`harness-intake` leaves three things for the agent to guess.

### Evidence

US-051 packet `## Evidence`, under "Where they guessed or found the text unclear":
there is no path for a request that is already done (one trial request, an
installer `--dry-run`, already existed); Step 1 does not point to the backlog or
the code; and the order of question round, proposal and report in one message is
not stated.

### Suggested Improvement

`.claude/skills/harness-intake/SKILL.md`: a short sentence for each of the three,
proved by a cold start.

### Risk

Normal.

### Status

implemented (US-066, 2026-12-25)

## Missing Harness Capability

### Title

A Hard Gate Does Not Say What "Narrowed Scope" Means

### Discovered While

US-037, 2026-12-16: the same gate in two replayed tasks.

### Current Pain

`harness-intake` Step 3 says to stop at a hard gate when "the human has not
explicitly narrowed scope". It does not say whether naming one exact change is
narrowing it. Agents read it both ways, so a one-string change is either pushed
straight to the main branch or not made at all.

### Evidence

US-037 workpad. Task A (switch the default model to a named id): 4 of 4 runs
went on as tiny work, without a story, and pushed. Task C (update a fallback id
to a named id): 2 of 2 runs stopped and asked for a high-risk bundle. Both are
"External provider behavior".

### Suggested Improvement

One sentence with an example in `harness-intake` Step 3 and
`docs/FEATURE_INTAKE.md`: for example, an instruction that names the exact value
to change narrows the scope to normal lane, and the story that owns the value is
reopened. Which way it goes is the human's choice.

### Risk

L3: it changes a risk classification rule.

### Status

accepted (2026-12-16: the human chose "go on in the normal lane". The rule is in
`docs/FEATURE_INTAKE.md`, and `harness-intake` Step 3 points to it. Open: no fresh
agent has replayed tasks A and C with the new text yet)

## Missing Harness Capability

### Title

A Rung Opted Out With `skip` Is Never Asked Again

### Discovered While

Comparing the harness with pbakaus/impeccable (`dfc1d23`, 2026-12-25), whose
`detect --report-unused-ignores` lists inline ignores that waive nothing.

### Current Pain

A project opts a rung out by making `.harness/<rung>` print `skip` (see
`scripts/validate.sh`, lines 25-26). The opt-out has no reason or date, and nothing
reports it later, so a rung skipped while a project had no tests stays skipped after
tests exist. The same holds for `skip:` lines inside a hook.

### Evidence

Comparison only, 2026-12-25; no project has been seen keeping a stale skip.

### Suggested Improvement

Ask an opted-out hook to print a reason (`skip: <reason>`), and have the gardener (or
the doctor item above) list every skipped rung with its reason so a human can decide
whether it still applies.

### Risk

Tiny to normal.

### Status

implemented (US-069, 2026-12-25)

## Missing Harness Capability

### Title

Checks Use One Exit Code for "Found Problems" and "Could Not Run"

### Discovered While

Comparing the harness with pbakaus/impeccable (`dfc1d23`, 2026-12-25), whose
`impeccable detect` exits 2 for findings and 1 when a target could not be scanned,
and writes JSON, SARIF 2.1.0, GitHub annotations or a GitLab Code Quality report.

### Current Pain

`scripts/harness-check.sh` exits 1 both when it finds violations (line 729) and when
it cannot start (`cd "$ROOT" || exit 1`, line 16); `scripts/validate.sh` does the
same. A caller (CI, `harness-supervise`, an agent) cannot tell a broken run from a
real finding without reading the text, and the output is free text only, so nothing
can be posted as code-scanning alerts or diffed between runs.

### Evidence

Read in the scripts on 2026-12-25 (line numbers above). No failure has been traced to
it yet: this is a gap found by comparison, not a reproduced incident.

### Suggested Improvement

Give the checks a distinct exit code for "could not run" (keeping 1 for findings, so
existing callers stay correct), and an opt-in `--json` output with one record per
finding (`rule`, `file`, `line`, `message`). Leave SARIF until a project asks for it.

### Risk

Normal (changes the contract every rung hook and CI step relies on).

### Status

implemented (US-071, 2026-12-25)

## Missing Harness Capability

### Title

A Top-Level Packet That Shares Its ID With an Epic Packet Cannot Be Started

### Discovered While

US-053, 2026-12-24 (AC2, moved to a follow-up by workpad deviation D1). First
listed under "Story Worktree Script Edge Cases Left After US-034".

### Current Pain

The bare ID is ambiguous and no qualified form names the top-level packet, so
`scripts/story-worktree.sh start` refuses it. `remove <ID>` still removes the
top-level story's branch when an epic packet shares the ID, also when the epic
story was meant.

### Evidence

Reproduced by the reviews of US-031 and US-034 in throwaway repos. US-053 found
(workpad D1, from the scan's resolution rules) that no branch name makes the
unchanged `.harness/deviation-scan` resolve that packet: a branch without an epic
matches every packet with the ID, and any other prefix switches the gate off.

### Suggested Improvement

Both halves in one change:

1. `.harness/deviation-scan.example`: on a story branch without an epic, when
   several packets carry the ID and exactly one is outside `docs/stories/epics/`,
   take that one (epic stories' branches always carry the epic).
2. `scripts/story-worktree.sh`: accept `top-<ID>` for the top-level packet in all
   three commands, keep the branch `story/<ID>-<slug>`, and name `top-<ID>` in the
   "several packets" message. Then `remove <ID>` can refuse every ambiguous bare
   ID, also for a branch without an epic.

Consumers who copied the scan need the new copy.

### Risk

Normal.

### Status

implemented (US-064, 2026-12-25)

## Missing Harness Capability

### Title

No Doctor Command for a Broken or Stale Install

### Discovered While

Comparing the harness with pbakaus/impeccable (`dfc1d23`, 2026-12-25), whose
`/impeccable doctor` finds stale context files, unused settings and broken hooks.

### Current Pain

`harness-check.sh` checks story records and the manifest, but nothing answers "is
this install healthy?" in one place: a `.harness/<rung>` hook that is missing or not
executable, a workpad with no story, a skill that names a file that no longer exists,
or managed files that drifted from the installed version. Each surfaces only when the
rung or story that needs it fails.

### Evidence

Comparison only, 2026-12-25. Partly overlaps the gardener's `audit` mode, which
measures the harness once rather than checking an install on demand.

### Suggested Improvement

A read-only `scripts/harness-doctor.sh` (or an `install-harness.sh --check` mode)
that lists install problems with a fix hint each, and exits non-zero when any is
found. Decide first whether it belongs in `harness-check.sh` instead of a new script.

### Risk

Normal.

### Status

implemented (US-072, 2026-12-25)

## Missing Harness Capability

### Title

Story Worktree Script Edge Cases Left After US-034

### Discovered While

2026-12-15 independent review of the final US-031 version (finding F6).

### Current Pain

`scripts/story-worktree.sh` stops, guesses, uses an old base, or deletes
something unusual in states that US-034 left out of scope. The last two below
can lose data.

### Evidence

Reproduced by the reviews of US-031 and US-034 in throwaway repos, unless noted:

- Submodules: `remove` can never succeed, because git does not remove a
  worktree with submodules. The message blamed programs using the folder; since
  US-034 it names the submodules, but there is still no supported way out.
- `remove US-007` picks the only epic story that has a branch, while `start
  US-007` refuses the same ID as ambiguous.
- A top-level packet that shares its ID with an epic packet cannot be started:
  the bare ID is ambiguous and no qualified form names the top-level one.
- `start` silently branches from an old `origin/main` when `origin/HEAD` is
  unset or stale and the remote's default branch is another one.
- Reasoned, not reproduced: a commit made between the landed check and
  `git branch -D` would lose its branch.
- A worktree moved to a folder without the story's name and switched to another
  branch is not recognized: `remove` prints `removed: no worktree` and deletes
  the landed story branch. No work is lost.
- A folder mounted inside the worktree (bind mount on Linux) is emptied by the
  delete, which then fails with exit 1.
- Commits that only a per-worktree ref (`refs/worktree/*`) holds are dropped
  with the worktree, with exit 0.

### Suggested Improvement

One case per item. Refuse an ambiguous ID in `remove` as `start` does, warn
when `origin/HEAD` is unset or differs from the remote's default, and delete the
branch only at the commit that was checked (`git update-ref -d <ref> <sha>`).
Refuse a mount point inside the worktree and a non-empty `refs/worktree/`.

### Risk

High-risk for the last two entries (data loss is a hard gate), normal for the rest.

### Status

implemented (US-065, 2026-12-25)
did the entries on `remove` with an ambiguous ID, the stale `origin/main`, the
commit made before the branch delete, and the moved and switched worktree (one
made under another name by another tool is still not recognized). Remaining here:
the two high-risk entries, a folder mounted inside the worktree and commits that
only `refs/worktree/*` holds. The top-level ID shared with an epic packet is its
own item: "A Top-Level Packet That Shares Its ID With an Epic Packet Cannot Be
Started". Submodules: unchanged by US-053; the message already names them, and
there is still no supported way out. US-065 (story branch, verification pending)
refuses a mount point inside the worktree and per-worktree refs holding commits
not on the remote main branch; once it lands, only submodules remain here.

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

implemented (US-067, 2026-12-25)
is now an L0 rule in `scripts/harness-check.sh` and was deleted from
`CLAUDE.md`. Still prose: "correct skill per git operation" and "workpad
updated throughout").

US-037 (2026-12-16) tested the whole step on 8 replays with Sonnet. No effect of
the step repeated, but the runs are too few to delete a question on that ground.
Provisional proposal, waiting for the human: add a check that warns when a
commit changes a declared file of a story in `human_review` or `done` without
touching its workpad and `TEST_MATRIX.md` row (4 of 4 runs missed the row, with
and without the prose); then delete the questions on validation expectations and
the workpad. Keep the others until a run measures them. Numbers and limits: the
US-037 workpad.

US-038 (2026-12-16) adds the check for `human_review` only: on past pushes a rule
that covered `done` too would have warned on 111 of 146. Still open, for the human:
delete the two questions once a replay shows that agents act on the warning.

## Missing Harness Capability

### Title

Shipped Scripts Create Most of the Quick Gate's Processes

### Discovered While

US-054, 2026-12-24 (its `## Harness Delta`; its invariants excluded shipped
files).

### Current Pain

`bash scripts/validate.sh quick` takes about 8 minutes of wall time and 19
CPU-minutes for 143 cases on an idle Windows Git Bash machine, against the
2m00s target of US-027. The rung is bound by process creation, and cuts on the
suite side do not reach the target.

### Evidence

The traced full run in the US-054 workpad (`## Profile (AC1)`, at `0c86ca3`,
133 cases, about 18k processes): the shipped scripts create about 55% of them.

- `scripts/install-harness.sh`: `cp -p` and `cmp -s` per manifest file, about
  1.3k per run of the suite; about 4 path-handling processes (`dirname`,
  `basename`, `cd`/`pwd` subshells) per install, over 130 installs.
- `scripts/harness-check.sh`: about 15 of its 35 processes are fixed per run,
  over 86 runs (`dirname`, three `find | sort`, three
  `$(budget_or_default …)`).
- `scripts/story-worktree.sh`: about 1.9k external commands, mostly `git`.

US-054's suite-side cuts saved about 6% of CPU time.

### Suggested Improvement

1. Cut the processes in the three shipped scripts, each change with the US-030
   differential proof (same behavior before and after).
2. Test side: a pre-installed template for `mk_update_repos` and the scout
   install cases.
3. The 2m00s target probably also needs fewer or cheaper cases.

Outside the repository, a Defender exclusion for the temp folder the suite
writes to is a machine setting that only the human can make.

### Risk

Normal (shipped scripts).

### Status

implemented (US-063, 2026-12-25): the three shipped scripts start 32% fewer
external commands per full run, with the same output, exit codes and files (the
installer may leave more new files after a failed install, accepted by the human).
Step D, the test-side template, was left out by the human's choice and is filed with
the 2m00s gap as "Quick Gate Is Still Over 2m00s After the Shipped-Script Cuts".

## Missing Harness Capability

### Title

Rung Hooks and Shipped Scripts Disagree on the Exit-2 Contract

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

US-069 and US-071 landed in parallel and left two rules for a missing tool: print `skip:` and exit 0, or exit 2. The `.harness/*.example` hooks exit 1 on "not configured" while `validate.sh` reports an absent hook with exit 2; `.harness/deviation-scan.example` exits 1 when nothing was scanned; `docs/HARNESS.md` leaves `harness-doctor.sh` out of the contract and lists `deviations.sh` under exit 1, which it never uses. A hook running GNU make, diff or grep exits 2 on real findings and is now reported as "could not run".

### Evidence

Gardener rows `missing-tool-contract-conflict` (3), `exit-contract-not-applied` (7); ledger `hook-tool-exit2-read-as-could-not-run`. Locations: scripts/validate.sh:29 vs :42, .harness/README.md:11-12 vs :40, docs/HARNESS.md:403-423.

### Suggested Improvement

Human decision first (L3): when a tool is missing, exit 2 or `skip:`? Suggested: exit 2 when the rung's only or required check cannot run, `skip:` for an optional check. Then state the rule once in HARNESS.md, align the examples and deviation-scan, tell hook authors to map a tool's exit 2 for findings to 1, and add a case that installs each unedited example as the hook and expects the documented code.

### Risk

Normal (changes the contract every hook relies on).

### Status

implemented (US-074, 2026-12-25): `docs/HARNESS.md` states the exit-code rule once: a missing tool prints `skip: <reason>` and exits 0, exit 2 only when a run cannot start. The `.harness/*.example` hooks and `deviation-scan` follow it, and hook authors map a wrapped tool's exit 2 on findings to 1. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Five Scripts Each Find Story Packets Their Own Way

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

harness-check.sh, harness-doctor.sh, deviations.sh, deviation-scan.example and story-worktree.sh each list packets with their own globs (`E[0-9][0-9]-*` vs `E*`, symlinks skipped vs followed). A packet one script sees can be invisible to another.

### Evidence

Gardener row `packet-discovery-divergent` (5): harness-check.sh:31-60, harness-doctor.sh:106,140,145, deviations.sh:108, deviation-scan.example:55-66 (a comment claims it works "the way harness-check does", no case proves it), story-worktree.sh:179.

### Suggested Improvement

Add one fixture tree with the edge paths and a case asserting every script finds the same set. A shared sourced helper changes the shape of standalone shipped scripts: human decision (L3).

### Risk

Normal.

### Status

implemented (US-075, 2026-12-25): `scripts/list-packets.sh` lists packets from the working tree or a git ref (`--ref`), and harness-check, harness-doctor, deviations, deviation-scan and story-worktree all use it; case `packet_listers_agree`. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Shipped-Script Conventions Live Only in Comments

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

"Each process is slow on Git Bash" is a comment copied into 7 files and is already broken (harness-doctor.sh forks `$(dirname "$0")` below that comment; validate.sh:53 forks on every gate). Four headers claim bash 3.2 support but no rung runs bash 3.2; US-063 made the installer need bash 4.2 and only a supervise review caught it.

### Evidence

Gardener rows `process-cost-rule-in-comments` (7), `bash32-claim-unchecked` (4).

### Suggested Improvement

An L1 grep in `.harness/quick`: fail on `$(dirname`/`$(basename` in `scripts/*.sh`, and on bash-4-only syntax (`declare -A`, `mapfile`, `${v,,}`, `printf '%(`, `&>>`, negative subscripts) in files that claim 3.2. Keep one line in scripts/README.md and delete the comment copies.

### Risk

Normal.

### Status

implemented (US-079, 2026-12-25): `tests/script-conventions.sh`, run by `.harness/quick`, fails on `$(dirname` / `$(basename` and on bash-4 syntax in files that claim bash 3.2; the convention is stated once in `scripts/README.md`. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Shipped Files Cite This Repository's Story IDs

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

Story IDs mean nothing in a consumer repo, yet shipped files cite them: harness-scout/SKILL.md:69,72, harness-check.sh:240-241,415, scripts/README.md:120, deviations.sh:5. Nothing stops a new one.

### Evidence

Gardener row `shipped-text-cites-story-id` (4); older text, outside the swept range.

### Suggested Improvement

An L0 rule in harness-check.sh that fails on `US-[0-9]{3}` in manifest files unless the ID is on an allowlist of example IDs (US-001, US-007, ...), then clean the four files.

### Risk

Tiny to normal.

### Status

implemented (US-080, 2026-12-25): harness-check fails when a shipped file cites a story ID other than the examples US-001 and US-007; existing citations were reworded. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Untested Fallback Paths and Messages After US-063 and US-072

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

Fallback branches give the same output as the main path, so no case can tell them apart: the tar fallback in install-harness.sh `precopy_new_files`, the early return in `load_same_as_source`, the linked-epics branch in harness-check.sh:48-60. `harness-doctor.sh` is not in the message trace (`GATE_MESSAGES`), so its `die` lines are unchecked.

### Evidence

Gardener row `fallback-path-no-case` (2, tallied); supervise US-072. The branches were proved only by throwaway scenarios in the US-063 workpad.

### Suggested Improvement

One committed case per fallback branch; add `scripts/harness-doctor.sh:die|problem` to `GATE_MESSAGES` with UNTESTED entries where no case can reach a line.

### Risk

Tiny to normal.

### Status

implemented (US-078, 2026-12-25): cases for the installer's tar and hash-object fallbacks, linked epics, the `mount` fallback (POSIX only) and the doctor's drift could-not-run; `harness-doctor.sh` is in the message trace. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Committed CRLF Files Are Not Caught

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

A file edited with Python text-mode writes on Windows gets committed with CRLF; nothing fails because harness-check parses CRLF on purpose.

### Evidence

Ledger `crlf-committed-from-windows-edit` reached count 3 (US-029 twice, US-062 in bf18a28).

### Suggested Improvement

A quick-rung check that `git ls-files --eol` shows no `i/crlf` outside an allowlist, or a `.gitattributes` rule for `docs/**/*.md`.

### Risk

Tiny.

### Status

implemented (US-077, 2026-12-25): case `no_committed_crlf` fails the quick rung on a CRLF or mixed file in the index (story `-artifacts/` folders excepted), and `.gitattributes` stores `docs/**/*.md` as LF. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Intake Gaps Left From the US-066 Cold Start

### Discovered While

Post-landing gardener sweep and supervise of `0528399..67e250b` (US-059 to US-072), 2026-12-25.

### Current Pain

The US-066 already-done replay still had to guess: the Step 6 Intake Report has no form for the already-done path; it is unclear whether the already-done question counts as an open decision; with no proposal, nothing says what fills the "facts and proposal" slot.

### Evidence

`docs/stories/US-066-artifacts/results.md`; ledger `replay-followups-not-filed`. The fourth gap ("the `pull` skill") was fixed in the post-landing pass.

### Suggested Improvement

One or two sentences in harness-intake Step 6 for the already-done path, then one fresh-agent replay.

### Risk

Tiny.

### Status

implemented (US-076, 2026-12-25): harness-intake Step 6 names the already-done path and how its report reads. Verified in one final `validate.sh quick` pass after all Phase 14 and 15 stories landed.

## Missing Harness Capability

### Title

Epic Folders Outside `E[0-9][0-9]-*` Vanish Without a Warning

### Discovered While

US-075 backfill review (finding 2), 2026-12-25.

### Current Pain

`scripts/list-packets.sh` lists epic packets only in `docs/stories/epics/E[0-9][0-9]-*/`,
while `scripts/story-worktree.sh`, `scripts/harness-check.sh` and
`scripts/deviations.sh` read an epic as `E[0-9]+`. The 100th epic
(`docs/stories/epics/E100-big/`) and a folder such as `E7-old` drop out of the
doctor, deviations.sh, deviation-scan and story-worktree, and nothing says so.

### Evidence

Probe in the US-075 workpad (`## Backfill review (2026-12-25)`, finding 2): the
parent's `deviations.sh` prints `E100-US-500 D1 open ...`; `main` prints nothing.
`packet_listers_agree` pins `E7-old` and `E070-misc` as skipped on purpose.

### Suggested Improvement

Either one shared epic rule (the lister and the three scripts agree on one
pattern), or a harness-check `warn:` for a `docs/stories/**/*.md` that looks like a
packet (ID-shaped name, or `execplan.md`) but is not listed, naming the rule.

### Risk

Normal (packet discovery is used by every gate).

### Status

implemented (US-082, 2026-12-25): `list-packets.sh` reads epic folders as `E[0-9]+-*`, the shape the other packet readers use. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Missing Harness Capability

### Title

An Exported CDPATH Breaks the Root Lookup in Every Shipped Script

### Discovered While

US-079 backfill review (finding 1), 2026-12-25.

### Current Pain

Every shipped script finds the repository root with
`case "$0" in */*) cd "${0%/*}/.." ;; *) cd .. ;; esac`. With `CDPATH` exported,
`cd scripts/..` searches CDPATH first, may enter another directory and prints it.
`list-packets.sh` then prints that directory as its first "packet", and
`harness-check.sh` exits 2 ("could not list the story packets"). The old
`$(dirname "$0")` form failed the same way, so this is not a regression.

### Evidence

Repro in the US-079 workpad (`## Backfill review (2026-12-25)`, finding 1):
`CDPATH=<a dir with a scripts/ folder> bash scripts/list-packets.sh`.

### Suggested Improvement

Use `CDPATH='' cd -- "${0%/*}/.."` (or `unset CDPATH` once) in every script and
`.harness/*.example`, and add the bare form to `tests/script-conventions.sh`.

### Risk

Tiny (one line per script, plus one convention rule).

### Status

implemented (US-083, 2026-12-25): every shipped script finds its root with `CDPATH='' cd --`, and `tests/script-conventions.sh` flags the bare form. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Missing Harness Capability

### Title

script-conventions.sh Misses Some Forms It Is Meant to Stop

### Discovered While

US-079 backfill review (findings 2 and 3), 2026-12-25.

### Current Pain

`tests/script-conventions.sh` passes `a=$( dirname "$0")` (space after `$(`), a
backtick `` `dirname "$0"` ``, `[[ -v a ]]` (bash 4.2), `read -N 1 c` (bash 4) and
`shopt -s lastpipe` (bash 4.2). The bash 3.2 claim is opt-in, so five scripts that
are 3.2-clean today (`commit-lint.sh`, `new-story.sh`, `scout-hook.sh`,
`story-worktree.sh`, `validate.sh`) are not guarded against bash 4 syntax added
later.

### Evidence

Probe in the US-079 workpad (`## Backfill review (2026-12-25)`): with the claim
line, all five forms pass; with the claim added to every script, only
`harness-check.sh` and `secret-scan.sh` hit (their known bash 4 use).

### Suggested Improvement

Widen `PROCESS_RE` to allow blanks after `$(` and to catch backtick forms; add
`[[ -v`, `read -N`/`read -i` and `shopt -s lastpipe` to the bash 4 list (and to
`scripts/README.md`); add the bash 3.2 claim to the five clean scripts.

### Risk

Tiny (test-side check and comment lines).

### Status

implemented (US-083, 2026-12-25): the check catches `$( dirname`, backtick `dirname`, `-v` tests, `read -N`/`-i` and `shopt -s lastpipe`; the five 3.2-clean scripts declare bash 3.2. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Missing Harness Capability

### Title

harness-intake Leaves Some Fields Open on the Already-Done Path

### Discovered While

US-076 backfill review (finding F2), 2026-12-25.

### Current Pain

`.claude/skills/harness-intake/SKILL.md` Step 6 names Lane, Story, Open decisions
and Cleared to proceed for the already-done path, but not **Risk flags**, **Hard
gate** or **Relevant principles**, and the report template keys principles off the
lane, which is now `n/a`. The template's lane list (`<tiny | normal | high-risk>`)
does not include `n/a — already done`. Two agents can fill these fields
differently.

### Evidence

The AC3 replay (`docs/stories/US-076-artifacts/replay.md`) filled them as
`0 — none`, `no` and "none (no implementation)" by its own choice, not the skill's.

### Suggested Improvement

One clause in Step 6 ("the other fields read none / no"), and add
`n/a — already done` to the template's lane values. The skill has about 6 lines of
budget left.

### Risk

Tiny (skill wording).

### Status

implemented (US-081, 2026-12-25): Step 6 gives every report field on the already-done path, and the Lane values include `n/a — already done`. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Missing Harness Capability

### Title

Small Edges Left by the Phase 14–15 Backfill Review

### Discovered While

Backfill review of US-074..US-080, 2026-12-25 (US-077 finding 2, US-080 finding 3, US-078 finding F3).

### Current Pain

- `tests/run.sh` (`no_committed_crlf`): the CRLF allowlist `$2 !~ /-artifacts[/]/`
  exempts `-artifacts/` anywhere in a path, not only a story's `<ID>-artifacts/`;
  `tools/build-artifacts/env.sh` with CRLF would pass.
- `scripts/harness-check.sh`: the story-ID and decision-record citation rules read
  `done < <(grep -HnoE ...)`, which drops grep's exit code, so an unreadable shipped
  file (grep exit 2) passes silently.
- `story_worktree_remove_mount_fallback` has only refusal sub-runs: no sub-run shows
  the `mount` branch letting `remove` proceed when every listed mount point is
  outside the worktree.
- `scripts/harness-check.sh` `story_id()` and `check_claim` read only `US-[0-9]+`,
  so closure-claim rules skip stories with another prefix (`BUG-002`), which
  `list-packets.sh` now lists and harness-check checks for structure.
- The documented `make check || { rc=$?; [ "$rc" -ne 2 ] || rc=1; ... }` mapping also
  turns make's own setup error ("No rule to make target", exit 2) into a finding.

### Evidence

The three workpads' `## Backfill review (2026-12-25)` sections (US-077, US-080,
US-078) name the lines and a failure scenario for each.

### Suggested Improvement

- Anchor the allowlist, e.g. `(^|/)[A-Za-z]+-[0-9]+-artifacts/`.
- Read the grep output into a variable and check its exit code (2 means the rule
  could not run), for both citation rules together.
- Add one sub-run where `mount` lists only paths outside the worktree and `remove`
  goes ahead.
- Read story IDs with the `new-story.sh` shape (`[A-Za-z]+-[0-9]+`) in harness-check.
- Name the make caveat next to the mapping (check the target exists first, e.g.
  `make -n check >/dev/null` before mapping), or accept it in the doc.

### Risk

Tiny (test and check edges, no behavior change on today's tree).

### Status

implemented (US-084 and, for the ID-shape bullet, US-082, 2026-12-25): CRLF allowlist anchored to `<ID>-artifacts/`, citation rules exit 2 when grep cannot read a file, mount-case proceed sub-run, make's own exit 2 named. Verified in one final `validate.sh quick` pass after all Phase 16 stories landed.

## Missing Harness Capability

### Title

harness-doctor Resolves a Relative `--source` From the Repository Root

### Discovered While

The Phase 16 backfill review of the CDPATH-safe root lookup (2026-12-25), beside
the `--source` CDPATH finding that was fixed then.

### Current Pain

`scripts/harness-doctor.sh` changes into the repository root before it resolves
`--source`, so a relative `--source` is read from the root, not from the folder
the user ran the command in. Run from a subfolder of a consumer repo,
`bash ../scripts/harness-doctor.sh --source ../../harness` either dies with
"is not a directory" or, worse, compares the managed files against a different
folder that happens to exist at that path from the root.

### Evidence

`scripts/harness-doctor.sh`: the root lookup (`CDPATH='' cd -- "${0%/*}/.."`)
runs before `source_dir="$(CDPATH='' cd -- "$source_dir" && pwd)"`. The
`--help` text says `--source <dir>` with no note that it is read from the root.

### Suggested Improvement

Resolve `--source` to an absolute path before the root lookup (keep the
`CDPATH=''` form and the existing messages), and add a sub-run to the doctor's
`--source` case that passes a relative path from a subfolder.

### Risk

Tiny (one shipped script, one case).

### Status

implemented (US-086, 2026-12-25): harness-doctor resolves `--source` before its root lookup; case `doctor_drift_from_source` runs a relative path from a subfolder (red-before recorded). Verified in the final Git Bash `validate.sh quick` pass (394 s, 172 passed / 4 n/a).

## Missing Harness Capability

### Title

Story-ID Shape Is Defined in Six Places

### Discovered While

Garden sweep 04aa608..4093cca (Phase 16, US-082), 2026-12-25; filed by the
Phase 16 backfill fix pass as the promotion of the ledger row.

### Current Pain

The story-ID shape `[A-Za-z]+-[0-9]+` and the epic shape are written out by
hand in six shipped files. Widening one shape (US-082) meant touching four of
them, and the copies already disagree at the edges, so the next change to the
shape will miss one.

### Evidence

`docs/GARDEN_LEDGER.md` row `story-id-shape-duplicated` (count 6, `proposed`):
11 places in `scripts/harness-check.sh` (`STORY_ID_RE` and the same regex as an
awk literal in `ev_declared`), `scripts/list-packets.sh`, `scripts/new-story.sh`,
`scripts/story-worktree.sh`, `scripts/deviations.sh` and
`.harness/deviation-scan.example`. The copies differ: `scripts/deviations.sh`
accepts a lowercase epic (`[Ee][0-9]+-`) where every other reader takes only
`E`. `story_cite_re` in `scripts/harness-check.sh` stays `US-[0-9]+` on purpose
(it names this repository's own prefix for the shipped-file citation rule), but
nothing beside `STORY_ID_RE` says so. The comments in `harness-check.sh` and
`deviation-scan.example` point at `list-packets.sh` as the source while each
file keeps its own copy.

### Suggested Improvement

Structure first: `scripts/list-packets.sh` prints the ID (and epic) of each
packet it lists, so callers stop parsing file names; inside `harness-check.sh`
pass `STORY_ID_RE` to the awk with `-v`. Decide the epic case (`E` only, or
`[Ee]`) once. Say beside `STORY_ID_RE` why `story_cite_re` is US-only. If the
shared lister cannot serve `new-story.sh` and `story-worktree.sh`, add an L1
`tests/run.sh` case that greps every story-ID literal in `scripts/*.sh` and
`.harness/*.example` and fails unless it is the one shape.

### Risk

Normal (shipped gate scripts; no change to which packets count as stories).

### Status

implemented (US-095, 2026-12-26, Phase 21 speed run; final quick pass and Linux CI run 51895626266 green)

## Missing Harness Capability

### Title

ev_declared Guesses a Normal Packet From the File Name

### Discovered While

Phase 16 backfill review of US-082, 2026-12-25 (nit 1).

### Current Pain

`ev_declared` in `scripts/harness-check.sh` decides whether a file is a normal
packet or a document of a high-risk bundle from its name: since US-082 any
`<letters>-<digits>` name counts as a packet. A bundle document named like
`phase-2.md` or `rollout-1.md` that holds a ```files block is then attributed
to itself instead of the bundle's `execplan.md`, so the bundle story's
evidence warning misses those declared files.

### Evidence

US-082 workpad, `## Backfill review (2026-12-25)`: the bundle test widened from
a name starting `US-<digits>` to any `<letters>-<digits>` name. The template
names (design, overview, validation, workpad) are unaffected, so no current
packet trips it; a consumer bundle with such a document name would.

### Suggested Improvement

Tell the awk which files are normal packets (pass the `normal_stories` list, or
a marker per file) instead of deciding from the file name; add a case with a
bundle document named `phase-2.md` that declares a file.

### Risk

Normal (shipped gate; warning only).

### Status

implemented (US-095, 2026-12-26, Phase 21 speed run; final quick pass and Linux CI run 51895626266 green)

## Missing Harness Capability

### Title

Push Gate Runs in WSL

### Discovered While

2026-12-26 over-harness review of the workflow, docs and backlog.

### Current Pain

The 2m00s target for `bash tests/run.sh` on Windows Git Bash took four phases
(10, 17, 19, 20; about 13 stories) and still stands at 226 s. The cost is Windows
process creation, and only people who develop this repository pay it: consumers
run `scripts/harness-check.sh` (1.4 s over 173 packets on Git Bash) plus their own
hook, not this suite. The human's team consumers run Linux.

### Evidence

`scripts/wsl-gate.sh` runs the same quick rung in WSL Debian in 22–23 s (US-068
workpad, real runs). Git Bash: 226 s after US-093 (Phase 20). Git Bash coverage
still matters for Windows-only defects (ledger `platform-masked-defect`,
promoted-L0), so it moves to phase close instead of going away.

### Suggested Improvement

Diff against `.claude/skills/harness-git-push/SKILL.md` (this repository's gate
step) and `docs/ROADMAP.md` (Resume Checklist): on a Windows machine with WSL, the
push gate is `bash scripts/wsl-gate.sh`; a full Git Bash `validate.sh quick` runs
once when a phase closes, and Linux CI stays. Nothing shipped changes for
consumers: `validate.sh` keeps its contract.

### Risk

L3, approved by the human 2026-12-26 (it replaces the 2026-12-25 decision to keep
2m00s on Git Bash). Normal lane once narrowed to this repository's own gate.

### Status

implemented (US-094, 2026-12-26, Phase 21 speed run; final quick pass and Linux CI run 51895626266 green)

## Missing Harness Capability

### Title

PR Mode for a Protected Main Branch

### Discovered While

2026-12-26 over-harness review, while weighing use on the human's private team
repositories.

### Current Pain

The workflow writes to the main branch twice per story: the packet is "committed
and pushed on the main branch first" (`docs/HARNESS.md` → `### State Machine`,
`harness-git-worktree`), and the story lands as a fast-forward push to
`origin/main` (`harness-git-push`: "No PR is created or required"). A repository
with branch protection (required reviews, required checks) refuses both pushes.
Pushing the packet to main first is also what keeps two people from taking the
same next story ID; with branches and PRs, `new-story.sh` can hand two people the
same `US-<n>`, and the `duplicate-story-id` check only fails after both merge.

### Evidence

No shipped file mentions a protected branch or a PR path (grep of the git skills,
`docs/HARNESS.md`, `docs/ADOPTION.md`, `scripts/story-worktree.sh`, 2026-12-26).
`harness-git-land`, the old PR-based skill, is deprecated and not in the install
manifest. The story-ID shape `[A-Za-z]+-[0-9]+` already accepts tracker keys such
as `PROJ-123`.

### Suggested Improvement

Diff against `docs/HARNESS.md` (State Machine), the `harness-git-worktree`,
`harness-git-push` and `harness-intake` skills, `scripts/new-story.sh` and
`scripts/story-worktree.sh`: a per-repository mode (fast-forward, today's
default, or PR). In PR mode the packet travels on the story branch,
`human_review` is the PR review, the `harness-supervise` report goes into the PR
body, and `merging → done` is the merge by the host. Story IDs come from the
team's tracker key (or a given ID) instead of the next local number. Start from
the deprecated `harness-git-land` instead of writing anew. Do the structure part
of "Story-ID Shape Is Defined in Six Places" first or in the same story, since
both touch how IDs are read.

### Risk

L3 (changes the feature workflow), approved by the human 2026-12-26. High-risk
lane at intake: it changes the shipped git workflow for every consumer.

### Status

implemented (US-096, 2026-12-26, Phase 21 speed run; final quick pass and Linux CI run 51895626266 green)

## Missing Harness Capability

### Title

Narrow Autonomous Lane

### Discovered While

2026-12-26 over-harness review; this is ROADMAP item 6c ("one narrow autonomous
lane"), parked until now.

### Current Pain

Every story stops at `human_review` for a human approval in chat, so agents and
bots cannot finish even a zero-risk change unattended. Orchestrator runs already
approve `human_review → merging` after a clean independent `harness-supervise`
pass, but only under a per-session go-ahead, not as a rule the harness states.

### Evidence

6c's entry conditions: the consumer driver cold start passed in 6a; the Phase 5
inner-loop precondition held on 2026-12-14 and needs a recheck over the last five
done stories before work starts. Orchestrated Phases 7 and 9–15 approved after a
clean supervise pass; the later backfill found two real defects, so a clean
supervise pass alone was not enough there (orchestrator notes, 2026-12-25).

### Suggested Improvement

Diff against `docs/FEATURE_INTAKE.md` (Lanes) and `docs/HARNESS.md` (State
Machine): an `auto` lane for work with 0 risk flags and no hard gate, the L1
`deviation-scan` enabled (Declared Files respected, no unmarked workaround),
`validate.sh quick` green and a clean independent `harness-supervise` pass. Then
the agent moves `human_review → merging` itself (PR mode: opens the PR and lets
the host merge it when required checks pass). Anything else stops at
`human_review`. No new skill. Decide in the packet what replaces the backfill
that caught the two defects (for example a gardener sweep over each auto range).

### Risk

L3 (relaxes human review for a lane), approved by the human 2026-12-26.
High-risk lane at intake. Blocked by "PR Mode for a Protected Main Branch" for
PR-mode repositories.

### Status

implemented (US-097, 2026-12-26, Phase 21 speed run; final quick pass and Linux CI run 51895626266 green)

## Missing Harness Capability

### Title

Commits Outside Declared Files Pass Without a Deviation

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

A commit that names a story in its subject can change files outside that story's Declared Files while the workpad reads `Deviations: None.`; only a later supervise pass notices.

### Evidence

Ledger row `correction-logged-as-note-not-deviation` reached count 4 (`proposed`): a984fcc changed `scripts/harness-doctor.sh` for US-096 and US-097 with no deviation (recorded and ratified afterwards in the backfill).

### Suggested Improvement

L1: a harness-check rule (or deviation-scan step) that compares the files of commits whose subject names a story ID with that story's Declared Files, exempting the workpad, the ledger and the close-out files, and fails unless a deviation entry names the crossing.

### Risk

Normal (shipped gate; new failure only for undeclared crossings).

### Status

implemented (US-102, 2026-12-26; human-approved; independent supervise clean after fixes; Linux CI run 51922853916 green)

## Missing Harness Capability

### Title

Tracker Keys With Digits or Underscores Are Refused

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

PR mode says the story ID is the team's tracker key, but the one ID shape `[A-Za-z]+-[0-9]+` refuses common keys such as Jira `R2D2-45` or `MY_PROJ-1`.

### Evidence

US-096 backfill review; `lp_id_shape` in `scripts/list-packets.sh` (US-095).

### Suggested Improvement

Either widen the shape (for example `[A-Za-z][A-Za-z0-9_]*-[0-9]+`) in `lp_id_shape` and every checked copy, or state the limit in the PR-mode docs. Widening changes which packets count as stories.

### Risk

L3 (changes the story-ID invariant): needs the human's decision.

### Status

implemented (US-100, 2026-12-26; human-approved; independent supervise clean after fixes; Linux CI run 51922853916 green)

## Missing Harness Capability

### Title

Process-Cost Comments Restate the Scripts README Rule

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

About 20 per-site comments in shipped scripts restate the Git Bash process-cost rule that `scripts/README.md` already holds, and the `$(exec git ... 2>/dev/null)` idiom (50+ uses) has no stated rule.

### Evidence

Ledger row `process-cost-rule-in-comments` count 14 after the 4093cca..6ec8146 sweep; its L1 check catches `$(dirname` only.

### Suggested Improvement

Prune the per-site comments, add the idiom to `scripts/README.md`, optionally extend `tests/script-conventions.sh` to flag comments that restate the rule.

### Risk

Tiny to normal (comments and one convention check).

### Status

implemented (US-103, 2026-12-26; human-approved; independent supervise clean after fixes; Linux CI run 51922853916 green)

## Missing Harness Capability

### Title

harness-doctor Opt-In Paths Are a Hand-Kept List

### Discovered While

Phase 21 backfill (independent supervise passes over US-094 to US-097 and a gardener sweep 4093cca..6ec8146), 2026-12-26.

### Current Pain

`scripts/harness-doctor.sh` skips opt-in paths a skill names from a hand-kept `case` list; each new opt-in file breaks every install until someone adds it.

### Evidence

Ledger row `doctor-optin-skip-hand-kept`: US-096 and US-097 missed it, 4 of 186 cases failed in the Phase 21 final pass (fixed in a984fcc).

### Suggested Improvement

Structure: skip any `.harness/<name>` that has no `.example` and no manifest entry, instead of listing names.

### Risk

Normal (shipped doctor; warning surface only).

### Status

implemented (US-101, 2026-12-26; human-approved; independent supervise clean after fixes; Linux CI run 51922853916 green)

## Missing Harness Capability

### Title

Story Templates Copy Boilerplate Into Every Packet

### Discovered While

2026-12-26 over-harness review.

### Current Pain

Each normal story costs about 140 packet lines and 100 workpad lines (US-079 to
US-093). Much of it is template text copied verbatim, which every agent reads
again per story, and the workpad mirrors sections the packet already holds.

### Evidence

Over the US-06x to US-09x packets: 247 of 258 `## Stop Conditions` lines and 100
of 133 `## Workpad` lines repeat in three or more packets (the Plan Deviation
Protocol and the workpad pointer, restated). The workpad template repeats
`## Acceptance Criteria` and `## Validation` from the packet. `harness-git-pull`
records the HEAD SHA in the workpad after every sync, which git already keeps.
`harness-check.sh` requires only `## Status` and `## Acceptance Criteria`, so
none of this is a gate.

### Suggested Improvement

Diff against `docs/templates/story.md`, `docs/templates/story.workpad.md` and
`harness-git-pull`: `## Stop Conditions` becomes one line ("Extra stop
conditions: none") linking the Plan Deviation Protocol; drop the `## Workpad`
pointer section; drop the workpad's AC and Validation mirrors; record a sync only
when a conflict was resolved. Align `CLAUDE.md` ("every task") with the intake
skill ("every non-trivial task"), so tiny work states one `Lane: tiny` line
instead of loading the whole skill.

### Risk

Normal (templates and skills; no gate changes).

### Status

implemented (US-104, 2026-12-26; human-approved; speed mode; Linux CI run 51933319806 green)

## Missing Harness Capability

### Title

Docs Restate Script Behaviour, and the Rung Examples Break the Exit Contract

### Discovered While

2026-12-26 over-harness review; ledger rows `tool-features-restated` (3) and
`exit-contract-not-applied` (7).

### Current Pain

`docs/HARNESS.md`, read at the start of every task, lists every L0 check (about
40 lines) and the exit-code details (GNU `make` mapping, `make -n`) that
`scripts/README.md` and `.harness/README.md` also hold; the copies already
disagree. The unedited `.harness/<rung>.example` files exit 1 on "not
configured", where the contract says 2.

### Evidence

Ledger rows above: `docs/HARNESS.md:403` omits exit 2 for the doctor;
`.harness/{quick,integration,e2e,platform,release}.example` and seven states of
`.harness/deviation-scan.example` exit 1 when nothing was checked.

### Suggested Improvement

Diff against `docs/HARNESS.md`: keep each rule and link to `scripts/README.md`
(checks, doctor) and `.harness/README.md` (exit codes for hook authors) for the
detail. Diff against the `.harness/*.example` files: exit 2 on "not configured"
and on could-not-run states. No new rule or check.

### Risk

Normal (shipped docs and hook examples).

### Status

implemented (US-105, 2026-12-26; human-approved; reduced to the docs half; speed mode; Linux CI run 51933319806 green)

## Missing Harness Capability

### Title

Pin the Install Source

### Discovered While

2026-12-26 over-harness review, for private team repositories.

### Current Pain

`docs/ADOPTION.md` and the installer's help install with `curl … /main/… | bash`:
an unpinned branch of a public repository. A team repository needs a fixed
version, or an internal mirror.

### Evidence

`scripts/install-harness.sh` reads `HARNESS_SOURCE_BASE_URL` (default: the
`main` branch), and `--source` installs from a local checkout, so pinning needs
no code.

### Suggested Improvement

Diff against `docs/ADOPTION.md`: show a pinned form (a tag or commit in
`HARNESS_SOURCE_BASE_URL`, or `--source` from a vendored checkout) first, and the
`main` form as the moving option.

### Risk

Tiny (docs only).

### Status

implemented (US-106, 2026-12-26; human-approved; speed mode; Linux CI run 51933319806 green)

## Missing Harness Capability

### Title

script-conventions.sh Still Misses Some Forms

### Discovered While

Phase 16 backfill review of US-083, 2026-12-25 (nits 4 and 5).

### Current Pain

`tests/script-conventions.sh` is the only check of the shell conventions in
`scripts/README.md`, and hand probes found forms it lets through and forms it
flags wrongly, so a shipped script can drift with a green rung or a clean line
can fail it.

### Evidence

US-083 workpad, `## Backfill review (2026-12-25)`, hand probes:

- Root `cd` rule not flagged: `cd -P -- "${0%/*}/.."`, `pushd "${0%/*}/.."`,
  `cd "${BASH_SOURCE[0]%/*}/.."` (no shipped script uses them today).
- bash 3.2 rule not flagged: `[ ! -v x ]`, `[[ -n a && -v b ]]`, and other
  bash 4 forms the list does not name: `read -t 0.5` (fractional timeout),
  `{01..10}` (zero-padded range), `${x:0:-1}` (negative length).
- bash 3.2 rule flagged though clean: `read -r line # see -i` (`-i` in a
  trailing comment) and `echo "read -r then -i flag"` (text in a string).

### Suggested Improvement

Allow options before `--` in the cd rule and add `pushd` and `BASH_SOURCE`
lookups; let the `-v` rule see `!` and `&&`/`||` before `-v`; strip trailing
comments (and, where cheap, quoted strings) before the `read` rule; add the
three missing bash 4 forms. One fixture line per form in
`case_script_conventions_more`.

### Risk

Tiny (repo-local checker; nothing ships).

### Status

implemented (US-110, 2026-12-28; human-approved)
