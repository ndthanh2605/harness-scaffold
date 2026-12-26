# harness-scaffold

A reusable preparation and execution harness for agent-driven software
development, delivered as an **overlay** that installs into any repository.

This is not an app template. It is a repository-level operating harness for
turning human intent or a product spec into agent-ready work — and then
guiding agents through that work safely and traceably.

The app is what users touch. The harness is what agents touch.

The design is a synthesis: it combines ideas from several independent harness
and agent-workflow projects, adapted and re-proven here. Each source, the
revision read, and what was taken from it is listed under
[Reference Sources](#reference-sources).

## Why This Exists

Coding agents are becoming useful enough to participate in real software work,
but the model alone is not the whole system. A repository also needs clear
instructions, shared product truth, validation loops, git workflow contracts,
and decision records so an agent can understand what matters before it changes
code — and behave predictably while doing so.

Harness Engineering is the practice of designing that operating environment.
The goal is not simply to make AI write code faster. The goal is to make
AI-assisted software development more reliable, inspectable, and easier for
humans to steer.

## Current State

This repository is in Harness v0. It contains no application code and no
product specification: its only product is the harness itself. Shipped
scripts are covered by their own test suite (`tests/run.sh`), which runs in
this repository's `validate.sh quick` gate. Progress and the ordered plan for
the remaining work are in `docs/ROADMAP.md`.

## Architecture

### Overlay model

The harness is a set of files that `scripts/install-harness.sh` copies into a
**consumer repository**. The consumer keeps ownership of everything else:

```text
harness-scaffold (this repo)                consumer repo
+--------------------------------+          +-----------------------------------+
| shipped payload (manifest)     | install  | CLAUDE.md  <!-- HARNESS:BEGIN --> |
|  - skills, docs, templates     | -------> |            managed block only     |
|  - scripts/, .harness/*.example|          | .claude/skills/harness-*, principle-*
|  - seed files (src:dst entries;|          | docs/  scripts/  .harness/        |
|    list: docs/ADOPTION.md)     |          | .gitattributes: managed block only|
|                                |          | + the project's own code and docs |
|                                |          | --update: refresh managed files,  |
|                                |          |   keep seeds                      |
+--------------------------------+          +-----------------------------------+
| local-only (never shipped)     |
|  - tests/run.sh, .harness/quick|
|  - docs/stories/, decisions/,  |
|    ROADMAP, handoff/, README   |
|  - harness-git-land (retired)  |
+--------------------------------+
```

- **One manifest.** The heredoc in `scripts/install-harness.sh` is the single
  list of shipped files. `harness-check.sh` fails if any file of a shipped
  skill (its `SKILL.md` or a `references/` file) is missing from the
  manifest, or if a local-only skill's file is in it.
- **Managed `CLAUDE.md` block.** Only the content between
  `<!-- HARNESS:BEGIN -->` and `<!-- HARNESS:END -->` belongs to the harness.
  Text outside the markers is the project's and is never touched.
- **Managed `.gitattributes` block.** Between `# HARNESS:BEGIN` and
  `# HARNESS:END`, it keeps the shipped scripts and `.harness/` at LF in every
  checkout, so an install committed on Windows also runs on Linux. See
  `docs/ADOPTION.md` → "Line Endings and the Exec Bit".
- **Optional scout hook.** `--with-scout` also installs a search hook and adds one
  entry to the project's `.claude/settings.json`; nothing else in that file changes.
  Its two files are listed in the installer apart from the manifest.
- **Seeds, not copies.** A seed is a `src:dst` manifest entry: it installs
  from `docs/templates/seed/` as a starting point the project then owns, and
  `--update` never touches it again. This repository's own filled-in versions
  stay here. The list of seeds is kept once, in `docs/ADOPTION.md` →
  "Upgrading an Existing Install"; `harness-check.sh` fails if it and the
  manifest differ.
- **Self-contained output.** Shipped files must not cite this repository's
  numbered decision records, because the consumer does not receive them.
  `harness-check.sh` enforces this.
- **Explicit invocation.** Skills run when the task loop or a human names
  them. Nothing runs on its own.

### Layers

The harness has four layers. Each one answers a different question for the
agent:

| Layer | Question | Lives in |
| --- | --- | --- |
| Preparation | What is this work, how risky is it, and what proves it done? | `docs/FEATURE_INTAKE.md`, `harness-intake`, `docs/product/`, story templates, `docs/TEST_MATRIX.md` |
| Execution | What state is the story in, and what must be true to advance? | `docs/HARNESS.md` → State Machine, workpad siblings, `harness-git-*` skills, Plan Deviation Protocol |
| Enforcement | How do we know a claim is true? | L0–L3 tiers: `harness-check.sh`, `.harness/deviation-scan`, `harness-supervise`, human review |
| Growth | Where does a lesson go so the next agent inherits it? | Growth Rule, `harness-gardener`, `docs/GARDEN_LEDGER.md`, `docs/HARNESS_BACKLOG.md` |

### Task loop

Every request passes through the same loop. Work that plainly fits the tiny
lane skips the intake skill: it states one line, `Lane: tiny`, and patches
directly; everything else starts with `harness-intake`:

```text
human intent
  -> harness-intake        classify input type, count risk flags, pick lane
                           (tiny | normal | high-risk), locate the story
  -> harness-git-worktree  the story's own worktree and branch (normal / high-risk)
  -> harness-git-pull      sync before editing
  -> work in the lane      tiny: patch directly
                           normal: story packet + workpad sibling
                           high-risk: multi-file bundle (execplan, design, ...)
  -> validate.sh <rung>    the validation ladder (always at least quick)
  -> harness-git-commit    explicit staging, secret-scan, commit-lint
  -> harness-supervise     independent re-verification (normal / high-risk)
  -> human review in chat  no PR gate
  -> harness-git-push      quick gate + range secret-scan, then land on main
                           (fast-forward only); the worktree is then removed
  -> harness delta         docs, matrix rows, backlog, ledger tallies
```

### Story state machine

Every story packet carries a `## Status` field. Agents move it only when the
gate for the next state is fully met:

```text
todo -> in_progress -> human_review -> merging -> done
              ^   rework <-'
        (any state) -> blocked
```

The story packet is a stable contract. The workpad sibling
(`<ID>-<slug>.workpad.md`, created with the packet by `scripts/new-story.sh`)
is the live execution log: plan, checked-off acceptance criteria, validation
commands, notes, and the `## Deviations` record. The gates themselves are
defined in `docs/HARNESS.md` → `### State Machine`.

### Enforcement tiers

A weaker level never implies a stronger one. Checks are preferred at the
cheapest level that catches the same failure:

- **L0, structural.** `scripts/harness-check.sh`, always on, needs no product
  code: story sections, workpad siblings, `## Declared Files`, unratified
  deviations, decision citations, the install manifest.
- **L1, source markers.** `.harness/deviation-scan`, opt-in per project.
- **L2, evidence and independent rerun.** `harness-supervise` re-verifies
  Declared Files, Deviations, Validation and Evidence in a fresh context
  before `human_review`.
- **L3, human confirmation.** Architecture direction, removing validation,
  the source-of-truth hierarchy, risk classification, and the feature
  workflow itself.

### Validation ladder

`scripts/validate.sh <rung>` is a stack-agnostic runner. Each rung dispatches
to a project-owned hook at `.harness/<rung>`:

```text
quick        harness-check.sh (always) + .harness/quick
integration  .harness/integration
e2e          .harness/e2e
platform     .harness/platform
release      .harness/release
```

A rung with no hook **fails**: it is never falsely green. A project opts a
rung out on purpose by making its hook print exactly `skip` and exit 0.

### Growth rule

The harness grows from friction. A lesson goes into the cheapest layer that
catches it: structure, then an L0/L1 check, then a test, then a model check,
then a skill, and prose last. A pattern earns a rule only after it recurs in
three distinct places, or after it causes a real bug. Until then, the
`harness-gardener` skill tallies it in `docs/GARDEN_LEDGER.md`.

## Skills

Each skill lives at `.claude/skills/<name>/SKILL.md`. All of the following
are shipped:

| Skill | Role |
| --- | --- |
| `harness-intake` | Classify the request, pick the lane, locate or propose the story (task start) |
| `harness-git-worktree` | One git worktree and branch per story; removed once the story has landed |
| `harness-git-pull` | Sync with the upstream before editing; record the result |
| `harness-git-commit` | Explicit staging, secret scan, deviation self-check, linted conventional message |
| `harness-git-push` | `validate.sh quick` + range secret scan, push, record the pushed range (no PR) |
| `harness-supervise` | L2 independent re-verification at `in_progress -> human_review` |
| `harness-gardener` | Periodic weed sweep; tallies patterns and promotes recurring ones to checks. Run `harness-gardener audit` once after installing into a repo for a baseline (rung timings, a start from the docs alone, where past bugs came from and whether a check would notice them again, one verdict per layer) |
| `harness-scout` | Hand a "where is X, what calls X" search to an Explore subagent that reads only the enclosing definitions; uses the scout hook when installed |
| `principle-default-posture` | Calibrate how autonomously to proceed at the start of a task |
| `principle-invariant-markers` | How `[INVARIANT]` marks a plan element that cannot change silently |
| `principle-plan-deviation` | Stop, record and ratify when a plan invariant must change |
| `principle-enforcement-tiers` | The L0–L3 levels and what each may confirm |

`harness-git-land` is retired: it stays here as reference only and is not
installed. `global-skills/harness-install` is a maintainer-level skill for
installing the overlay from any project directory.

## Scripts

| Script | Role |
| --- | --- |
| `scripts/validate.sh` | Validation-ladder runner |
| `scripts/harness-check.sh` | L0 self-check of the harness's own artifacts |
| `scripts/secret-scan.sh` | Refuse secret-looking paths before a commit or push |
| `scripts/commit-lint.sh` | Enforce the commit message contract |
| `scripts/new-story.sh` | Scaffold a story packet and workpad from templates |
| `scripts/story-worktree.sh` | Create, find and safely remove a story's worktree |
| `scripts/deviations.sh` | List the plan deviations recorded in every workpad, filterable (read-only) |
| `scripts/install-harness.sh` | Install or update the overlay in a target repo (not shipped) |
| `scripts/scout-hook.sh`, `scripts/scout-enrich.py` | Optional search hook (`--with-scout`): name the definition around each hit |
| `tests/run.sh` | Fixture-based tests for the scripts above (local-only) |

## Repository Structure

```text
harness-scaffold/
  CLAUDE.md                          agent entrypoint (task loop, source hierarchy)
  README.md
  .claude/skills/                    shipped skills (see Skills)
  .harness/
    quick                            this repo's own quick hook (local-only)
    *.example                        hook templates per rung, plus deviation-scan
  docs/
    HARNESS.md                       full operating model
    FEATURE_INTAKE.md                input types, risk flags, lanes
    ARCHITECTURE.md                  architecture discovery rules
    EVIDENCE.md                      what counts as proof per kind of change
    GLOSSARY.md  ADOPTION.md
    TEST_MATRIX.md                   behavior-to-proof control panel
    HARNESS_BACKLOG.md               proposed harness improvements
    GARDEN_LEDGER.md                 gardener tallies
    ROADMAP.md                       ordered plan across sessions (local-only)
    product/  demo/
    stories/                         story packets, workpads, bundles
    decisions/                       decision records (local-only)
    templates/                       story, workpad, high-risk bundle,
                                     decision, spec-intake, validation, seed/
  global-skills/harness-install/     maintainer-level install skill
  scripts/                           see Scripts
  tests/run.sh                       script test suite (local-only)
```

## Try The Flow

The fastest way to understand the harness is to inspect a tiny example:

- `docs/demo/README.md`: shows how a simple product idea becomes product docs,
  stories, validation expectations, and decisions before implementation starts.

## Install Harness Into A Project

For a team repository, pin the version: install from a checkout of a chosen
commit, or put the same commit SHA or tag in the `curl` URL and in
`HARNESS_SOURCE_BASE_URL`, as `docs/ADOPTION.md` → "Step 1: Install the harness"
shows. The commands below install the moving `main` branch. From a target
project directory, run:

```bash
curl -fsSL "https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh?$(date +%s)" | bash -s -- --yes
```

`CLAUDE.md` is always merged safely: if the target has no `CLAUDE.md`, a
fresh one is created; if it already has one, only the content between
`<!-- HARNESS:BEGIN -->`/`<!-- HARNESS:END -->` is created or replaced —
everything else in that file, written by the target project, is never
touched. `CLAUDE.md` existing is never itself a reason to stop or prompt.
`.gitattributes` is merged the same way.

If the target already has `docs/` or `scripts/`, choose one:

```bash
# Keep existing files and add only missing Harness files
curl -fsSL "https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh?$(date +%s)" | bash -s -- --merge --yes

# Back up and replace existing Harness-owned files individually; anything
# else already under docs/ or scripts/ that the installer doesn't ship is
# left exactly where it is
curl -fsSL "https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh?$(date +%s)" | bash -s -- --override --yes
```

Or install into a specific path:

```bash
curl -fsSL "https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh?$(date +%s)" | bash -s -- --directory /path/to/project --yes
```

If the target already contains `docs/` or `scripts/`, interactive installs ask
whether to `1. Merge`, `2. Override`, or `3. Stop`. Non-interactive installs
using `--yes` stop before writing unless `--merge` or `--override` is
provided. Use `--dry-run` to preview changes. The installer itself and this
repository's installer story are not copied into the target project.

After installing, a consumer project defines its product truth in
`docs/product/` from its own spec, and fills in `.harness/<rung>` hooks for
its stack.

## Reference Sources

This harness was not designed in a vacuum. The index below records what was
read, at which revision, and what was actually taken from it. Each link is a
snapshot pinned to the revision inspected — it is a survey record, not a claim
that the harness was derived from that commit at the time an earlier decision
was written. Sources marked internal are named without a public URL.

| Source | Revision read | What was taken |
| --- | --- | --- |
| [repository-harness cutover](https://github.com/hoangnb24/repository-harness/commit/485fd4062be1c71b27c1c9e5585ac4cd2faa7e06) | `485fd40` (historical alias `harness-experimental`) | Explicit skill invocation, the managed `CLAUDE.md` block, and the consumer workflow shape |
| [Harness² components](https://github.com/google-research/harness2/blob/6868817518876de8fd170c6a8354daca273b6191/README.md#harness-components) | `6868817` | The component inventory and its grouping (context construction, tool interface, delegation, middleware) — surfaces vs. evidence |
| [Harness² `has_experience`](https://github.com/google-research/harness2/blob/6868817518876de8fd170c6a8354daca273b6191/harness2/core/library.py#L43-L47) | `6868817` | Experience records require non-empty `cue`, `lesson`, `evidence` — the evidence field is not optional |
| [pstack `poteto-mode`](https://github.com/cursor/plugins/blob/9e278fe4d4ecd8bfe98b1b79bf4be662efb338cc/pstack/skills/poteto-mode/SKILL.md) | `9e278fe` | A thin optional router over external skills, with a fallback for every touchpoint; its autonomy default is explicitly rejected |
| [Symphony SPEC](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/SPEC.md) | `be10a1b` | The workspace/story execution shape behind the state machine and workpad sibling |
| [SWELSP](https://github.com/THU-WingTecher/swelsp/tree/7248816ac053cc0fb774b542f06b0954fd16cae0) | `7248816` | The code of `scripts/scout-enrich.py` (search hits annotated with their enclosing definition), under the MIT License |
| chronicler ADR 0006 (internal precedent) | internal record | The plan-deviation and invariant-marker conventions |

### Tracked Versions

The table above records what was taken and from which revision. This one records
how far each repository has been followed, so a later check only has to read what
is new. After reading a repository's changes, update its row.

| Repo | Version | Last checked commit | Checked | Notes |
| --- | --- | --- | --- | --- |
| hoangnb24/repository-harness | `harness-v0.1.10` + 3 | `485fd4062be1c71b27c1c9e5585ac4cd2faa7e06` | 2026-12-22 | |
| google-research/harness2 | `0.1.0` (no tags) | `6868817518876de8fd170c6a8354daca273b6191` | 2026-12-22 | |
| cursor/plugins | pstack `0.15.51` | `559923e0c8236ab1ca43d0ccf56a634248053548` | 2026-12-22 | Only `pstack/` is followed (last changed in `aa9d1df`); the rest of the repo moves often |
| openai/symphony | `v0.0.3` + 1 | `be10a1b79df723d6d7612b5651c8522704dafb2e` | 2026-12-22 | |
| mattpocock/skills | `v1.3.2` + 70 | `6634aff3416b6cd9cc6ac825ab68349096ff35eb` | 2026-12-22 | Nothing taken yet |
| THU-WingTecher/swelsp | `0.1.0` (no tags) | `7248816ac053cc0fb774b542f06b0954fd16cae0` | 2026-12-22 | `scripts/scout-enrich.py` is a port of this commit |

`+ N` means N commits after that tag. To see which repositories have moved, run
this from the repository root (Bash, needs network):

```bash
grep -E '^\| [^ ]+/[^ ]+ \|.*`[0-9a-f]{40}`' README.md | tr -d '`' |
while IFS='|' read -r _ repo _ seen _; do
  repo=${repo// /} seen=${seen// /}
  now=$(git ls-remote "https://github.com/$repo" HEAD | cut -f1)
  if [ -z "$now" ]; then echo "ERROR    $repo"
  elif [ "$now" = "$seen" ]; then echo "same     $repo"
  else echo "CHANGED  https://github.com/$repo/compare/$seen...$now"; fi
done
```

Nothing in these tables is a dependency. No link here is fetched at install time,
and the harness works with none of these repositories present.
