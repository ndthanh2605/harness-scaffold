# Harness Adoption Guide

This guide covers how to bring the harness into a project — both projects starting from
nothing (greenfield) and projects with existing code and conventions (brownfield). The two
paths are meaningfully different and are documented separately.

Read `docs/HARNESS.md` for the operating model this guide assumes. Read
`docs/FEATURE_INTAKE.md` before running any work through the harness.

---

## Part 1: Greenfield Projects

A greenfield project has a fresh repo — typically nothing beyond a `git init` and maybe a
README. The harness installs without conflict and shapes the project from day one.

### Step 1: Install the harness

Run the installer against your new project directory. For a team repository,
pin the harness version, so that every machine and every later `--update`
installs files you have read.

#### Pinned (recommended)

From a vendored checkout or an internal mirror, at a commit you chose:

```bash
git clone <harness repository or internal mirror> /path/to/harness-experimental
git -C /path/to/harness-experimental checkout <commit>
bash /path/to/harness-experimental/scripts/install-harness.sh --directory /path/to/project --yes
```

Run from a checkout, the installer copies that checkout's files and downloads
nothing. A full clone also lets `--update` name the files you had edited (see
"Upgrading an Existing Install").

Or by `curl`, with a commit SHA (or a tag) in place of `main`:

```bash
# From within the project directory:
base=https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/<commit>
curl -fsSL "$base/scripts/install-harness.sh" | HARNESS_SOURCE_BASE_URL="$base" bash -s -- --yes
```

The script that `curl` fetches downloads every other file from
`HARNESS_SOURCE_BASE_URL` + `/<path>`, which is the `main` branch when the variable
is unset. Set both to the same ref, or the script of one version installs the files
of another. Put the variable before `bash`, not before `curl`: `bash` is the
process that reads it. For an internal mirror, set `base` to the URL that serves
the raw files of that ref (the folder that holds `CLAUDE.md`); the downloads send
no credentials, so a mirror that needs a login takes the checkout form above.
Write the ref in the install commit message (`chore: install harness <commit>`),
so the next upgrade knows where it starts.

#### Moving (`main`)

To take whatever is on `main` now (fine for a trial, not for a team repository):

```bash
# From within the project directory:
curl -fsSL https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh \
  | bash -s -- --yes
```

The installer copies the harness file manifest — `CLAUDE.md`, `HARNESS.md`,
`FEATURE_INTAKE.md`, story templates, decision templates, `.claude/skills/`, and more — into
your project. It does not scaffold app code, package configs, or CI. Those arrive only when
a story needs them.

On Windows, read "Line Endings and the Exec Bit" below before you commit a
`.harness/` hook. After install, commit the harness baseline:

```bash
git add -A
git commit -m "chore: install harness <commit>"
```

### Step 2: Orient — read the three files

Before writing any code or spec, read in this order:

1. `CLAUDE.md` — the agent entrypoint. This is what every agent reads first.
2. `docs/HARNESS.md` — the operating model: what the harness does, how work flows, the
   execution state machine, and the growth rule.
3. `docs/FEATURE_INTAKE.md` — the gate every non-trivial task passes
   through before implementation.

This takes 10 minutes. It prevents the next 10 hours of confusion.

### Step 3: Write your initial spec

The spec is your job, not the harness's. Write what the product does — user-facing behaviors,
not implementation decisions. It can be rough; the harness will process it.

The spec does **not** live permanently in the repo. Treat it as input material that gets
decomposed into product docs, stories, and decisions. After decomposition, stop extending the
spec — extend the product docs instead.

A useful spec answers:
- Who uses this product and what do they want to accomplish?
- What are the 3–5 core behaviors the product must have on day one?
- What are the hard constraints (platform, compliance, latency, data model)?

Save it anywhere for now (even a scratch file). It enters the harness in the next step.

### Step 4: Run intake — turn the spec into harness artifacts

Open a Claude Code session in the project directory and provide your spec. The agent will:

1. Classify it as a **New spec** input type (see `docs/FEATURE_INTAKE.md`).
2. Create product doc stubs in `docs/product/` — one file per product domain.
3. Identify candidate story slices.
4. Propose an initial `docs/decisions/0001-*.md` for any architecture choices already made
   (language, framework, data store, deployment target).

You do not need to get this perfect. Product docs grow and correct themselves as stories are
executed. The goal of the first intake pass is to have something concrete to work from, not
a complete specification.

### Step 5: Create your first story

Pick the smallest behavior from the spec that delivers visible value. Create a story packet
from the template:

```bash
cp docs/templates/story.md docs/stories/US-001-<short-name>.md
```

Fill in:
- **Status**: `todo`
- **Lane**: run the risk checklist in `docs/FEATURE_INTAKE.md` — most first stories are
  `normal`, but auth or data-model work is `high-risk`
- **Product Contract**: which `docs/product/*.md` file governs this behavior
- **Acceptance Criteria**: 2–5 concrete, testable conditions
- **Validation**: what command will prove it works

Add a row to `docs/TEST_MATRIX.md` for this story.

### Step 6: Execute the story

When you're ready to implement, hand the story to Claude Code (or dispatch via
`opencode-dispatch`). The agent will:

1. Create the story's own worktree and branch (`harness-git-worktree`), once the story
   packet is pushed on your main branch.
2. Run `harness-git-pull` there to sync the branch.
3. Fill in the workpad (`docs/stories/US-001-<name>.workpad.md`, created with the packet)
   and update its Plan and Notes throughout the implementation.
4. Transition the story status through the state machine as gates are met.
5. Advance to `human_review` when validation is green, and present the work in chat.

You review, approve or give feedback, and the story lands.

### Greenfield operating rhythm

After the first story, the rhythm becomes:

```
new intent → intake → story packet → execution → review → merge → next
```

Every two or three stories, check whether the harness needs to grow: did an agent repeat
manual reasoning that should be a template? Did a validation command get invented three times
that should be in the matrix? That friction belongs in `docs/HARNESS_BACKLOG.md`.

---

## Part 2: Brownfield Projects

A brownfield project has existing code, existing conventions, and possibly existing docs,
`CLAUDE.md`, or agent config. The harness needs to fit alongside what already works —
not replace it wholesale.

**The key insight:** the harness governs future work, not past work. Do not write stories
for work that is already done. Start using the harness for new work and let it grow
naturally. One baseline audit after installing (Step 6) is different: it reads the codebase
to find what will trip up agents, and each finding you act on becomes new work.

### Step 1: Audit conflicts before installing

Run a dry-run to see what the installer would change:

```bash
bash /path/to/harness-experimental/scripts/install-harness.sh \
  --directory /path/to/project --dry-run
```

Review the output for:

| Conflict type | Risk | Action |
|---------------|------|--------|
| `CLAUDE.md` exists | Low — merged, never overwritten | None. The installer adds or refreshes only the `<!-- HARNESS:BEGIN -->`…`<!-- HARNESS:END -->` block and keeps everything outside it, in every mode (backup in `.harness-backup/`) |
| `.gitattributes` exists | Low — merged, never overwritten | None. Only the block between `# HARNESS:BEGIN` and `# HARNESS:END` is added or refreshed (see "Line Endings and the Exec Bit") |
| `docs/` exists | Low — `--merge` installs only missing files | Use `--merge`; existing docs are untouched |
| `scripts/` exists | Low | Protected; `--merge` skips conflicts |
| `.claude/skills/` exists | Low | Installer adds new files only |

### Step 2: Install with the right flags

**Safest for most brownfield projects:**

```bash
bash /path/to/harness-experimental/scripts/install-harness.sh \
  --directory /path/to/project --merge --yes
```

`--merge` keeps every existing file under `docs/` and `scripts/` and installs only the
harness files that are missing. Your existing docs are preserved.

**If an earlier copy of the harness files is already there and should be replaced:**

```bash
bash /path/to/harness-experimental/scripts/install-harness.sh \
  --directory /path/to/project --override --yes
```

`--override` replaces each harness file that already exists at its install path, after
copying it to `.harness-backup/<timestamp>/`. Files the harness does not ship are left alone.
It also replaces the starter files a project usually owns (such as `docs/stories/backlog.md`),
so to refresh an existing install use `--update` instead (see "Upgrading an Existing Install").

`CLAUDE.md` is handled the same way under every flag; see Step 3.

### Step 3: Integrate CLAUDE.md

The installer never overwrites `CLAUDE.md`. If the file exists, the installer appends the
harness block between `<!-- HARNESS:BEGIN -->` and `<!-- HARNESS:END -->`, or refreshes that
block if it is already there. Everything outside the block stays as it was. The previous file
is copied to `.harness-backup/<timestamp>/CLAUDE.md`.

After install, open `CLAUDE.md` and check how your rules sit next to the harness block:

1. Do not edit inside the markers. The next install or `--update` replaces that block.
   Put project-specific sources, checklist items and rules outside it, for example:

   ```markdown
   ## Project-Specific Rules

   [your existing CLAUDE.md content here]
   ```

2. Review for conflicts: if your existing rules contradict the harness (e.g., a different
   commit format), decide which wins and document the decision in `docs/decisions/`.

### Step 4: Map existing work — do the minimum

Resist the urge to document everything. Do only this:

**In-flight work (being actively developed):**
- Create a story packet for each active work stream
- Set `Status: in_progress`
- Fill in AC and Validation based on what you already know
- Create a workpad sibling and note current state in Notes

**Planned future work:**
- Create story packets at `Status: todo`
- This is the work the harness will govern going forward

**Completed past work:**
- Leave it alone. Do not create stories for code that is already shipped and stable.
- Exception: if a past architectural decision is still load-bearing and agents need to know
  about it, write a brief ADR in `docs/decisions/`.

**TEST_MATRIX:**
- Do not audit existing tests into the matrix all at once.
- Add rows only as you create new stories or touch existing behaviors.

### Step 5: Retroactive ADRs — only what agents need

Look at your project's most important past decisions: the ones an agent would make wrong
without knowing about them. Common examples:

- Why a non-obvious framework or library was chosen
- Why a data model is shaped a certain unusual way
- Why an API contract diverges from a standard convention
- Why a security decision was made a certain way

Write an ADR for each one that still shapes future work. Use `docs/templates/decision.md`.
Number them starting from `0001`. The goal is not completeness — it is preventing agents
from undoing deliberate choices.

A useful test: "If a new agent saw only the code and not this ADR, would it make a costly
mistake?" If yes, write the ADR. If no, skip it.

### Step 6: Run the baseline audit once

Commit the install, then ask your agent to run `harness-gardener audit`. It records how long
your checks take, what the fix history repeats, and one verdict per layer. Do not fix
everything it finds: pick two or three items and take each through intake as its own story.

### Step 7: Run your first intake

Pick the next piece of planned work and run it through `docs/FEATURE_INTAKE.md` as if the
harness had always been there. Classify it, create a story packet, run the risk checklist.

This is the moment the harness becomes real. The first intake pass reveals whether your
product docs are good enough to anchor a story. If they aren't — and for most brownfield
projects they won't be yet — the intake will surface what's missing. That's the friction the
harness is designed to catch.

### Step 8: Stabilization — expect friction for 2–4 stories

The first few stories through a brownfield harness will feel slower than before. This is
normal. The harness is learning the shape of your project:

- Agents will find gaps in the product docs — fill them.
- Risk classifications will feel off at first — adjust the intake notes.
- Existing conventions (commit format, branch naming, test structure) may conflict with
  harness defaults — document the winning convention in `CLAUDE.md` or a decision record.

After 2–4 stories, the friction drops sharply. The harness has enough context to operate
autonomously on routine work.

**Do not skip this friction.** The `docs/HARNESS_BACKLOG.md` file exists precisely to
capture it. Agents should be adding items there when they hit repeated confusion.

---

## Upgrading an Existing Install

`--merge` never changes a file that exists, so it does not bring harness
changes to an install. Use `--update`, dry run first:

```bash
bash /path/to/harness-experimental/scripts/install-harness.sh \
  --directory /path/to/project --update --dry-run
bash /path/to/harness-experimental/scripts/install-harness.sh \
  --directory /path/to/project --update --yes
```

To stay pinned, move the checkout to the new commit you chose first
(`git -C /path/to/harness-experimental fetch` and `checkout <new commit>`), then
run the two commands above. By `curl`, set the new ref in both places, as in
"Step 1: Install the harness":

```bash
base=https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/<new commit>
curl -fsSL "$base/scripts/install-harness.sh" \
  | HARNESS_SOURCE_BASE_URL="$base" bash -s -- --directory /path/to/project --update --dry-run
curl -fsSL "$base/scripts/install-harness.sh" \
  | HARNESS_SOURCE_BASE_URL="$base" bash -s -- --directory /path/to/project --update --yes
```

Without `HARNESS_SOURCE_BASE_URL`, a `curl` run of `--update` takes its files from
`main`, whatever ref the script came from.

- **Managed files** (skills, templates, `docs/HARNESS.md`, the gate scripts,
  `.harness/*.example`) that differ from the new version are copied to
  `.harness-backup/<timestamp>/` and replaced. A file that differs only in
  line endings (CRLF) is left alone. If you edited a managed file, take your
  change back from the backup, or move it to a file the harness does not
  manage.
- **Your edits are named.** The last lines of the run, and of the dry run, name
  each replaced file that held edits of yours (`edited`) and each file the
  harness no longer ships that is still there (`retired`, never deleted). This
  needs a full git clone of the harness as the source. From a download, a
  shallow clone or `curl`, the installer says that it cannot tell.
  Edits inside the `.gitattributes` block are replaced without a name.
- `.harness-backup/` ignores itself in git. Delete it when you have what you
  need from it.
- Without a terminal, add `--yes`. `--dry-run` works without it.
- **Seeds** are yours once installed and are never touched. A missing seed is
  created. The seeds are these files (`scripts/harness-check.sh` keeps this
  list equal to the installer's `src:dst` manifest entries):

  ```seeds
  docs/ARCHITECTURE.md
  docs/HARNESS_BACKLOG.md
  docs/TEST_MATRIX.md
  docs/GARDEN_LEDGER.md
  docs/stories/README.md
  docs/stories/backlog.md
  ```
- `CLAUDE.md` is merged by marker, as on every install: only the
  `HARNESS:BEGIN/END` block changes.
- `.gitattributes` is merged the same way, between `# HARNESS:BEGIN` and
  `# HARNESS:END`. After the first `--update` that adds the block, refresh
  the files you already have checked out (next section).
- `--update` refuses a target without `docs/HARNESS.md`. Install it first.
- **The scout hook** (search results that name the enclosing function or class) is
  off unless you add `--with-scout` to an install or an update. It adds one entry to
  `.claude/settings.json`, after a backup, and stops before writing anything if it
  cannot do that safely. Later runs of `--update` refresh its files without the
  option. How to check, complete or remove it: `scripts/README.md`.
- **Check the install** before and after an update, or when a rung or story
  fails for no clear reason. It only reads, and names each problem with its fix
  (a hook that cannot run, a rung a story expects with no hook, a workpad with
  no story, a skill naming a missing file); with `--source`, also the managed
  files that are missing, out of date, edited by you, or no longer shipped.
  Exit 1 means it found something, 2 that it could not run:

  ```bash
  bash scripts/harness-doctor.sh --source /path/to/harness-experimental
  ```

---

## Line Endings and the Exec Bit

A project that is used on both Windows and Linux (WSL and CI included) loses
two things on the way: Git for Windows can check scripts out with CRLF, which
bash on Linux cannot run, and it does not record `chmod +x`.

### What the `.gitattributes` block does

Every install adds a block between `# HARNESS:BEGIN` and `# HARNESS:END` to
`.gitattributes`, and refreshes it later. It sets `text=auto eol=lf` for
everything under `.harness/` and `text eol=lf` for each script the harness
ships, so git checks these files out with LF on every system. With `text=auto`
git leaves a hook that is a compiled program alone. The block covers no other
path, and the installer changes nothing outside the markers. The previous file
is copied to `.harness-backup/<timestamp>/`.

The last matching line wins in git. To treat one of these paths differently,
add your rule below the block; a rule for it above the block has no effect. A text file under `.harness/` that must keep
CRLF needs this, for example:

```text
/.harness/fixtures/*.csv -text
```

Git ignores a `.gitattributes` that is a symbolic link. The installer then
writes no rules and prints a warning: replace the link with a regular file and
run the installer again with `--update`.

### Commit a hook with its exec bit

`chmod +x` is enough on Linux and macOS. On Windows, set the bit in git, then
commit:

```bash
git add .harness/quick
git update-index --chmod=+x .harness/quick
git ls-files -s .harness/quick    # starts with 100755
```

`scripts/harness-check.sh` fails on every system when git tracks a rung hook
(`quick`, `integration`, `e2e`, `platform`, `release`) without the bit.

### Refresh files that already have CRLF

The block acts when git checks a file out. A working tree that already has
CRLF keeps it, and `--update` leaves a file alone when only its line endings
differ. Run this once in Git Bash or on Linux, in each such working tree,
after the block is in `.gitattributes`. It removes the CR from tracked files
that git must keep as LF, and it keeps your uncommitted edits:

```bash
git -c core.quotePath=false ls-files --eol | grep -E 'w/(crlf|mixed) .*eol=lf' | cut -f2 | while IFS= read -r f; do
  sed -i 's/\r$//' "$f"
done
```

`git status` now lists each of these files. Run `git add` on them: a file that
differed only in line endings drops out of the list. What stays is your own
edits, and files that were committed with CRLF. Commit those too.

---

## Optional: Protected Main Branch (PR Mode)

By default every story writes to the main branch twice: its packet is pushed
there first, and the finished story lands as a fast-forward push. A host that
protects the main branch (required reviews or required checks) refuses both
pushes. Such a repository writes `pr` in `.harness/git-mode` and commits it
(through a pull request, since the branch is protected):

```bash
printf 'pr\n' > .harness/git-mode
git add .harness/git-mode
```

Then, per story (`docs/HARNESS.md` → `### State Machine`, **Git mode**):

- The ID is the story's key in your tracker (`PROJ-123`), or one you give the
  agent. A key is a letter, then letters, digits or `_`, a dash and digits
  (`R2D2-45`, `MY_PROJ-1`); `E07-R2D2-45` names that key in epic `E07`. The
  harness never computes the next local number in PR mode, so two people
  cannot be handed the same ID; the tracker keeps keys unique.
- `story-worktree.sh start <ID> <slug>` makes the story branch before the
  packet exists; the agent writes the packet in that worktree and commits it on
  the story branch.
- When the story is ready for review, the agent first makes one close-out
  commit (status `done`, Evidence, test matrix, any backlog or roadmap
  close-out), then runs `harness-supervise` so its report covers that
  Evidence, then pushes the story branch and opens the pull request with
  `gh pr create`, the supervise report in its body. Without `gh` it gives you
  the branch and the body to open the pull request yourself.
- The pull request review is the human review. Requested changes are pushed to
  the same branch, which takes in the main branch by merge, never by rebase.
- The host merges the pull request; the agent never merges it. Afterwards
  `story-worktree.sh remove <ID>` deletes the worktree and the branch, also
  after a squash or rebase merge (git 2.38 or later).

No file, or `ff`, keeps the default flow unchanged. Any other content makes the
scripts refuse until it is `ff` or `pr`.

---

## Optional: Auto Lane

By default every story stops at `human_review` until you approve it in chat.
The auto lane lets the agent land a zero-risk normal-lane story without that
approval (`docs/FEATURE_INTAKE.md` → Lanes, Auto; `docs/HARNESS.md` → `### State
Machine`, **Auto lane**). It is off until you turn it on, and only you should:

1. Enable `.harness/deviation-scan` first (copy `.harness/deviation-scan.example`
   and wire it into `.harness/quick`); the lane needs it.
2. Write and commit the switch (in PR mode, through a pull request):

   ```bash
   printf 'on\n' > .harness/auto-lane
   git add .harness/auto-lane
   ```

Which stories may enter the lane is listed once, under Auto in
`docs/FEATURE_INTAKE.md` → Lanes; the checks that keep a story in it are listed
under **Auto lane** in `docs/HARNESS.md` → `### State Machine`. The workpad
records each check, and any failed check stops the story at `human_review` as
before.

In PR mode the lane only adds the supervise and gardener reports to the pull
request body; the agent still only opens the pull request. Branch protection
never merges anything by itself: you do, or an auto-merge or merge queue that
you turn on. The agent may not turn on auto-merge. Delete the file, or write
anything other than `on`, to turn the lane off.

---

## Optional: Choosing a Subagent Workflow

This is an optional reference, not an execution gate. The consumer repository
owns model selection, tool permissions, and workflow. Nothing below changes the
state machine, the validation ladder, or any human gate; the harness works with
no subagents at all.

Model names below are placeholders that happen to be current — substitute your
own. Subagents are useful once a task splits into units with independent,
checkable outcomes.

| | A — Lead-led implementation | B — Draft, review, then delegate |
| --- | --- | --- |
| Roles | A strong lead model (e.g. Opus) writes the plan, the main code, and the integration; the orchestrating agent runs checks and collects evidence; a script replaces an agent whenever the command and its expected result are already known. | The orchestrating agent and a drafting model read the repo and draft the plan; a strong reviewer critiques it; a fast/cheap model implements the approved units; the lead integrates and decides accept/escalate. The planner does not re-slice work mid-run. |
| When it pays off | The safe starting point for small repos, one-shot changes, shared state, or invariants that cross several branches. Example: changing the installer's merge/override contract. It also pays off when a worker does something mechanical under a settled contract (build a fixture to spec) while the lead keeps the code that joins the branches. | Only try it with enough work to amortize review turns: several independent units with their own tests, touching no shared file or state. Example: fixing several independent adapters against one agreed contract and one agreed fixture pattern. |
| When to switch | A unit that fails its contract goes back to the lead, not to a pre-baked solution handed to the worker. | If the only problem is a wrong citation or one missing test case, revise the plan for one round and review the delta. If the reviewer has to re-derive callers, or invariants/AC must be re-fixed, or the work has to be re-split — move to A and call it a replan. If the plan is good but the code cannot be separated that way, keep the plan and let the lead write the code (`B-plan/A-execute`); that is not a full B result. |

**Small units and verification (both workflows).**

- Describe before/after and the files a unit may touch (at most two is a useful
  pilot rule), and include one test that fails for the right reason before
  handing it off. No UI, design, or policy decision may still be open.
- The worker codes in its own worktree and does not commit or push. A worktree
  is not a sandbox — it does not bound what the worker can reach.
- The lead reads the whole diff and runs 1–3 holdouts that were never in the
  prompt. A green worker test is not a review.
- Worker test evidence records: revision SHA, input/fixture, command, exit
  status, observed output, and what was **not** tested. Re-running that test is
  not a final review.
- One retry is allowed for a local mistake when the contract and the proof are
  unchanged. Stop immediately if the worker loosens a test or an expectation,
  exceeds its scope, or touches an invariant; a second failure returns to the
  lead.
- `harness-supervise`'s fresh, independent rerun and every existing human gate
  stay in force. Reviewing the plan does not replace the final review, a green
  test is evidence rather than a review, and plan review does not authorize the
  merge: an L3-category touch still needs the human confirmation
  `docs/HARNESS.md` → `**Enforcement.**` reserves for it.

**Compare before adopting.** Measure A and B as pairs on the same snapshot, AC,
conditions, and holdouts, scored independently; keep model and effort fixed
within each arm and report how many cases were missing or blocked. Measure
quality, first-pass rate, and rework before lead time, wall time, and
tokens/requests per accepted task — including plan review, replanning, tests,
fixes, and failed turns. Do not infer cost from a shared wallet balance. Five
pairs of the same kind is a reasonable initial pilot threshold, not universal
evidence. Widen B only within the kind of work already measured, and only when
quality holds and lead time drops; never switch the whole project's default.

**What this is based on, qualitatively:** test-green code still needs holdouts
and semantic review — two already-tested units in one pilot were caught by a
diff/holdout pass, and snippet-level review missed the exact lines in three
correctness defects. A strong reviewer also recommended A as the safe starting
baseline and B per work type. There is no controlled A/B result yet; treat the
recommendation as a hypothesis to test, not a benchmark or a project rule.

---

## Optional: Scout Enrichment

An agent that searches for a name gets lines, and then often reads whole files to
learn where those lines are. With this hook each search result also says which
function or class holds the hit and its line range (`src/a.py:5-9 Parser/parse`), so
the agent can read that range only. It works on `grep -n`, `rg -n` and the Grep tool,
for Python, JavaScript, TypeScript, Go, Rust, Java, Ruby, PHP, C, C++, C# and Kotlin.

**What it costs.** An entry in the `.claude/settings.json` that everyone in the
repository shares; Python 3.9+; a Python package and its grammars on each
machine (about 25 MB to download, 55 MB on disk); and time on each Bash or Grep call. On one Windows machine a search took about
0.5 s longer and any other Bash call about 0.1 s; on Linux it is less. A person who
lacks the Python parts loses nothing: the hook then adds nothing.

1. Install it. Add `--dry-run` first to see what would change:

   ```bash
   bash scripts/install-harness.sh --directory <project> --merge --with-scout
   ```

   For a project that already has the harness, use `--update` in place of `--merge`.
2. Get the Python parts, once per machine; nothing is downloaded by itself. Write
   `python3` for `<python>`, or `py` on Windows. The last lines of the installer's
   output give the same commands for the Python that it found.

   ```bash
   <python> -m pip install "tree-sitter-language-pack>=2.2,<3"
   <python> scripts/scout-enrich.py --download-grammars
   ```

   If pip says that the system manages this Python, make a virtual environment, use
   its Python in both commands, and activate it before you start Claude Code.
3. Check with `<python> scripts/scout-enrich.py --status`, which prints `active`,
   `no-pack` or `no-grammars`. Then start a new Claude Code session.
4. Commit `.claude/settings.json`, `.gitattributes` and the two files,
   `scripts/scout-hook.sh` and `scripts/scout-enrich.py`. Each teammate does steps 2 and
   3 on their own machine.

The `harness-scout` skill, which every install ships, tells an agent and its search
subagents to read only the line range the hook names; without the hook it reads a
window around each hit instead.

**Turn it off** for one person with `SCOUT_ENRICH=off` in their environment. **Remove
it** for everyone by deleting the entry with `scout-hook.sh` from
`.claude/settings.json`, and then the two files.

---

## Shared Checkpoints

Regardless of greenfield or brownfield, the harness is working when:

- [ ] Every new task is classified via `docs/FEATURE_INTAKE.md` before implementation starts
- [ ] Story packets are created before implementation, not after
- [ ] `docs/TEST_MATRIX.md` has a row for every story
- [ ] Agents update the workpad throughout execution, not just at the end
- [ ] Story status transitions happen at real gates, not optimistically
- [ ] `docs/HARNESS_BACKLOG.md` grows with friction — agents are noticing and capturing it
- [ ] `docs/decisions/` grows when architecture changes — not every change, just the load-bearing ones

If any of these are consistently skipped, the harness is being bypassed. Investigate why —
usually it means a template is unclear, a rule is missing from `CLAUDE.md`, or a lane
boundary is wrong for the project.
