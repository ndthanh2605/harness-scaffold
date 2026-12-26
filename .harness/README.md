# `.harness/` — project validation hooks

The harness ships a language-agnostic runner (`scripts/validate.sh`) but **no
tool-specific commands**. Each validation rung maps to one executable hook in this
directory. This is how the generic scaffold adapts to any stack (Node, Python,
Rust, Go, …) without editing harness scripts.

## How it works

`scripts/validate.sh <rung>` runs `.harness/<rung>` if it exists and is
executable; the hook's exit code is the rung's result. What each code means, why a
missing tool prints `skip:` instead of failing, and how to map a wrapped tool's own
exit 2 for a finding (GNU make's failed recipe) to 1 are stated once in `docs/HARNESS.md` →
Validation Ladder, **Exit codes**. Rungs:

| Rung | Meaning |
| --- | --- |
| `quick` | format, lint, typecheck, unit tests, architecture check |
| `integration` | backend / database / provider / service checks |
| `e2e` | user-visible end-to-end flows |
| `platform` | shell / desktop / mobile / deployment smoke |
| `release` | full suite, log checks, performance smoke |

`quick` is special: it **always** runs `scripts/harness-check.sh` first (the
harness self-check, which needs no product code), then your `.harness/quick` hook
if present. Both run even when the first one fails, and either one failing fails the
rung. A harness-only repo therefore passes `quick` with no hook at all.

## The honest-unconfigured rule

A rung whose hook is **absent fails** (`validate.sh <rung>` exits non-zero) — it is
never falsely green. This is deliberate: an agent must not claim a rung passes
before it exists. To deliberately opt a rung out (genuinely not applicable to this
project), make its hook print `skip: <reason>` as its only output and exit 0, for
example `echo "skip: no browser UI"`. `validate.sh` shows the reason, and the
`harness-gardener` sweep lists every opted-out rung with it, so the opt-out is asked
about again once the reason may no longer hold. A bare `skip` still works but prints
a `warn:` line asking for the reason.

To skip one check inside a rung (a lint tool that is not installed; see **Exit
codes** in `docs/HARNESS.md`), print a line
that starts with `skip:` (or `n/a:` when the check cannot apply on this machine) and
the reason, then go on with the other checks. The rung
keeps its exit code, but a passing rung then ends with
`=== validate:<rung> passed with N skipped check(s) ===` and names each skipped
check. Read that line as "not fully checked", never as a full pass.

## Setup

Copy the example for each rung you want and make it executable:

```bash
cp .harness/quick.example .harness/quick
chmod +x .harness/quick
$EDITOR .harness/quick    # replace the sample commands with your stack's
git add .harness/quick
git update-index --chmod=+x .harness/quick
```

The last command puts the exec bit in git. Git on Windows does not record
`chmod`, and `scripts/harness-check.sh` fails when a tracked hook lacks the bit,
because the hook could not run in a Linux checkout. The harness block in
`.gitattributes` gives every text file in this folder LF line endings. Git
leaves a compiled program alone.

Commit your real hooks — they are project policy. The `*.example` files are
shipped by the scaffold and are safe to keep alongside your real hooks; a
re-install never overwrites a hook you have created.

## Writing a hook: failure messages

- Every failure line states the fix, as `<what is wrong> — <what to do>`.
  `scripts/harness-check.sh` follows the same convention, so an agent can act
  on the message without looking up prose.
- A hook never exits silently. Print a message before every `exit` that is not
  0. Keep the `trap ... ERR` line the examples carry after `set -euo pipefail`:
  it reports the line number of any command that trips `set -e` (a failing
  `[ test ] && cmd` ending a loop, a pipe into `head`, a failing `find`).

## Optional: git mode (`.harness/git-mode`)

Not a rung: a one-line setting that says how a story lands on the main branch.

| Content | Flow |
| --- | --- |
| no file, or `ff` | Push to the main branch: the packet first, then the story branch as a fast-forward. The default. |
| `pr` | The host protects the main branch: the packet travels on the story branch, and the story lands by a pull request that the host merges. Story IDs come from the team's tracker (`PROJ-123`). |

Blanks and line endings around the word are ignored, and so is a UTF-8 BOM
before it; a blank inside it is not. Any other content makes
`scripts/new-story.sh` and `scripts/story-worktree.sh` refuse, naming the two
values, so a typo never falls back to the other flow. A file saved as UTF-16
(PowerShell 5.1's default for `>` and `Out-File`) is refused by name: save it
as UTF-8 or ASCII. To use PR mode:

```bash
printf 'pr\n' > .harness/git-mode
git add .harness/git-mode
```

The harness ships no copy of this file, so a re-install never sets the mode.
What changes in PR mode: `docs/HARNESS.md` → `### State Machine`, **Git mode**,
and the `harness-git-worktree` and `harness-git-push` skills.

## Optional: auto lane (`.harness/auto-lane`)

Not a rung: a one-line setting, written only by a human. Holding `on`, it lets
intake put a narrow class of low-risk stories in the auto lane, where the agent
moves `human_review → merging` itself once fixed checks hold. No file, or any
other content, is off. The harness ships no copy of this file. The rules:
`docs/HARNESS.md` → **Auto lane**, and `docs/FEATURE_INTAKE.md` → Lanes, Auto.

```bash
printf 'on\n' > .harness/auto-lane
git add .harness/auto-lane
```

## Optional: plan-deviation marker gate

`deviation-scan.example` is an opt-in, language-agnostic check that enforces the
Plan Deviation Protocol (`docs/HARNESS.md`) mechanically: it fails on workaround
markers added without a `DEVIATION:` annotation, on new source files missing
from the active story's `## Declared Files`, and on a file changed by a commit
whose subject names a story (`feat(US-007): ...`, `fix(US-001,US-007): ...`)
when no named story declares it (a line, or a folder line ending in `/`), it is
not the story's own packet, workpad or bundle nor one of the `RECORD_FILES` set
at the top of the hook, and no `### D<n>` entry under the workpad's
`## Deviations` names it. A rename counts as its new path only, so moving an
undeclared file into a declared folder passes (a rename that also rewrites most
of the file reads as a delete plus an add); a delete counts as the deleted
path. The story's `<ID>-artifacts/` folder is its own. The check sees only
commits whose subject names the story: commits naming no story, merges, and
commits already on the remote's default branch (`origin/HEAD`, else
`origin/main` or `origin/master`) are not read, so on story work make the story
ID the commit scope. Its summary line counts the commits left out, and says
`nothing checked` when the whole range is already on the remote. A named story
with no packet gets a `note:` line; if the commits cannot be read the scan
prints a `FAIL` line and exits 2 (could not run). Copy it to `.harness/deviation-scan`
(executable, like a rung hook), configure its source globs at the top of the
file, then call it from your `quick` hook if you want it.

The copy is yours: `install-harness.sh --update` refreshes only
`deviation-scan.example`, so an existing `.harness/deviation-scan` does not
gain new checks. Re-copy it from the `.example` (and redo your settings at the
top) after an update.

How it picks what to check:

- **Active story.** On a `story/<ID>-<slug>` branch, the packet whose ID is
  exactly `<ID>`. When epics each restart at `US-001`, name the branch
  `story/<epic>-<ID>-<slug>` (for example `story/E07-US-007-login`): the scan
  then takes the packet with that ID under `docs/stories/epics/<epic>-*/`.
  An epic is `E` and digits as the folder name has them (`E07` for
  `E07-auth/`, `E7` for `E7-old/`); `E07` and `E070` are different epics.
  Otherwise (the push-to-main workflow), the one packet whose
  `## Status` is `in_progress`. No `in_progress` story → prints `skip`, exits 0.
  Several → lists them and exits 2 (nothing scanned). `STORY_DIR=<dir>` forces every `*.md` in
  `<dir>`.
- **Diff base.** Off a story branch, the first `HEAD: <sha>` the
  `harness-git-pull` skill recorded in the story's workpad, so the scan still
  sees the story's commits after they are pushed. On a story branch, or with no
  recorded SHA, the merge-base with the main branch: `origin/HEAD`, else the
  first of `main`, `master`, `origin/main`, `origin/master` that exists. The
  scan prints which ref it used. `DEVIATION_MAIN=<ref>` sets the main branch;
  `DEVIATION_BASE=<ref>` sets the base itself.
