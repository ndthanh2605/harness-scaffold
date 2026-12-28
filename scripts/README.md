# Scripts

This directory is reserved for harness automation.

## Installer

The upstream installer applies the Harness v0 operating files and folder
structure to a target project directory. It defaults to the current directory,
accepts a target path, and asks interactive users whether to `1. Merge`,
`2. Override`, or `3. Stop` when the target already contains `CLAUDE.md`,
`docs/`, or `scripts/`.
Non-interactive installs stop on those protected paths unless `--merge` or
`--override` is provided.

These commands install the moving `main` branch. To pin a version, run the
installer from a checkout of a chosen commit, or give the `curl` URL and
`HARNESS_SOURCE_BASE_URL` the same commit SHA or tag (`install-harness.sh --help`
shows both; the harness repository's `docs/ADOPTION.md` explains them).

```bash
curl -fsSL "https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh?$(date +%s)" | bash -s -- --yes
```

```bash
curl -fsSL "https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh?$(date +%s)" | bash -s -- --merge --yes
```

In every mode the installer also writes one marked block in the target's
`.gitattributes` (LF for `.harness/` and the shipped scripts) and leaves the
rest of that file alone. It takes the script names from its manifest. After you
add a script to the manifest, refresh this repository's own block with
`bash scripts/install-harness.sh --directory . --merge --yes`.

The installer must stay limited to harness files. Do not use it to scaffold
application source folders, package scripts, CI, tests, platform shells, or fake
validation commands. The installer script is not part of the installed project
payload.

## Validation And Support Scripts

These are harness automation (not application source), so they are exempt from the
"no application scaffolding" rule above. None of them hardcodes a language or
toolchain — that keeps the scaffold general.

- **`validate.sh <rung>`** — language-agnostic validation runner. Rungs:
  `quick | integration | e2e | platform | release`. Each rung dispatches to a
  project-owned hook at `.harness/<rung>` (see `.harness/README.md`). `quick`
  always runs `harness-check.sh` first, then the hook even when that check fails;
  either one failing fails the rung. An unconfigured rung **fails** (exits
  non-zero) — it is never falsely green, so this is the opposite of a fake
  validation command.
- **`harness-check.sh`** — harness self-check (doc-lint), the L0 level of
  `docs/HARNESS.md` → Plan Deviation Protocol. Needs no product code; it is the
  always-on base of `validate:quick`. Each failure line states its fix. It fails on:
  - a story packet without `## Status` or a valid status value, a normal packet
    without `## Acceptance Criteria`, an `in_progress` story without its
    workpad, a `## Declared Files` fence that is not closed, or two packets
    with one story ID (within the top level or within one epic);
  - a `done` story whose workpad still has an unratified (`open`) deviation, in
    any wording (`(status: open, waiting for X)` too) but not in quoted text,
    and `Pending` Evidence on a `done`, `human_review` or `merging` story;
  - a backlog (or archive) item marked `implemented`, or a ROADMAP item ticked
    `[x]`, that names a story that is not done;
  - a decision record that `docs/HARNESS.md` names and that does not exist;
  - where `scripts/install-harness.sh` exists: a manifest that disagrees with
    the shipped skills in either direction (every file under a
    `.claude/skills/<name>/` directory, `SKILL.md` and its `references/` alike,
    is in the manifest unless the skill is local-only, and every entry exists),
    a tracked file under `scripts/` that is neither shipped nor local-only, and
    a `docs/ADOPTION.md` seeds block that differs from the manifest's seeds;
  - where `scripts/install-harness.sh` exists, in a shipped file (a manifest
    source, or the managed block of `CLAUDE.md`):
    a citation of a numbered decision record (`docs/decisions/<NNNN>-*`,
    `Decision <NNNN>`, `ADR-<NNNN>`), because the installer ships none (cite
    the `docs/HARNESS.md` section that states the rule instead); on the same
    files and the scout hook's, a story ID of the harness repository
    (`US-<n>`), which means nothing in a consumer repo (the example IDs
    `US-001` and `US-007` pass);
  - a `docs/TEST_MATRIX.md` without its `## Matrix` heading or header row;
  - a `.claude/skills/<name>/SKILL.md`, the project's own included, with no
    closed frontmatter block or no `description` (a missing `name`, or one
    other than `<name>`, only warns; the frontmatter is not parsed as YAML);
  - a rung hook (`.harness/quick`, `integration`, `e2e`, `platform`,
    `release`) that git tracks without the exec bit, which `validate.sh` could
    not run in a Linux checkout; a symlink is judged by the file it points to.

  It only warns (`warn:`, exit code unchanged) on a file over its line budget
  (a `SKILL.md` over 200 lines, the managed block of `CLAUDE.md` over 150,
  `docs/HARNESS_BACKLOG.md` over 800; `HARNESS_BUDGET_SKILL`,
  `HARNESS_BUDGET_CLAUDE_MD`, `HARNESS_BUDGET_BACKLOG` override), and on
  evidence (`warn: evidence:`, repeated at the end of `quick`) when a declared
  file outside `docs/` of a `human_review` story changed after its workpad or
  its `TEST_MATRIX.md` row: renew them and tell the human, or go to `rework`.
  Exit 0 clean, 1 on a finding, 2 when it could not run.
- **`new-story.sh <US-ID> <slug> [--high-risk]`** — scaffolds a story packet (and
  workpad) from `docs/templates/`. In PR mode (`.harness/git-mode` holds `pr`)
  the ID is a tracker key and the packet is committed on the story branch. An
  ID is a letter, then letters, digits or `_`, a dash and digits (`US-001`,
  `R2D2-45`, `MY_PROJ-1`): `lp_id_shape` in `list-packets.sh`.
- **`story-worktree.sh start | path | remove <ID>`** — one `git worktree` per
  story on branch `story/<ID>-<slug>`, next to the repo in `<repo>.worktrees/`
  (`STORY_WORKTREE_DIR` overrides). `start` refuses a story whose `## Blocked By`
  names a story that is not `done`. `remove` refuses uncommitted changes,
  commits that are not on the main branch (also on a `refs/worktree/*` ref), a
  folder mounted inside, and a worktree nested in this one. It
  unlinks links and junctions instead of deleting through them, and prints the
  ignored paths it deletes. On Windows it needs `powershell.exe`. Called by `harness-git-worktree`.
  In PR mode `start <ID> <slug>` makes the branch before the packet exists (no
  `## Blocked By` check without a packet on the main branch), `start` checks
  out a story branch that is only on origin tracking it, and `remove` also
  takes a branch the host merged by squash or rebase, when a commit on the
  main branch already holds its changes (git 2.38 or later; never through a
  merge driver set in `.gitattributes`, and never on a patch-id, which ignores
  whitespace). Git alone decides, no outside tool. When it cannot tell, it
  refuses and says how to delete a merged branch by hand. Both scripts refuse a `.harness/git-mode` that holds
  neither `ff` nor `pr`, and one saved as UTF-16.
- **`deviations.sh [--status open|ratified] [--story <ID>] [--invariant <text>]`** —
  read-only list of every plan deviation in the workpads of the current tree
  (all four locations, epic stories as `E07-US-007`): story, entry, status,
  title, `Crosses invariant` (or `Invariant crossed`) text, workpad path, then
  `entries: N, open: M, unknown: U`. An entry is a heading `### D<n> - title
  (status: open)` under any heading of the workpad. The filters combine.
  Entries in HTML comments and fenced blocks (the workpad template) are
  skipped; a status that is not `open` or `ratified` (or given twice) shows as
  `unknown`. What it cannot read it warns about on stderr, with exit 0: a
  `## Deviations` section with `D<n>` or `status:` text but no entry, a
  heading like `#### D2` or `### Deviation 7`, a line of that section that
  starts like an entry (`**D2 (status: open).**`, `- D3 (status: open)`) but is
  not a `###` heading, a workpad ending inside an open comment or fence. The deviations of a story that has not landed are on its own
  branch, not in this tree. A report, not a gate: `harness-check.sh` is the gate. The gate
  reads entries the same way, and also fails on an open one that this report only
  warns about.
- **`harness-doctor.sh [--source <harness clone>]`** — read-only health check of
  the install, run on demand (after an install or update, or when a rung fails
  for no clear reason), not on every rung. One `problem:` line per finding, each
  with its fix: a `.harness/<rung>` hook that is not executable or has CRLF line
  endings, a rung an unfinished story's `## Validation` expects (`validate.sh
  <rung>`) with no hook, a workpad with no story packet, a skill that names a
  file in backticks that does not exist. With `--source`, it also runs that
  harness's installer as `--update --dry-run` (which writes nothing here) and
  lists managed files that are missing, out of date, edited by the project, or
  no longer shipped. It also prints one `opt-out: rung '<rung>' (.harness/<rung>):
  <reason>` line for each rung hook whose only command prints a `skip` line (read,
  never run); an opt-out is a choice, not a problem. It knows one plain shape: a
  single `echo`, `printf` (a format with only `%s`) or `exec echo` of literal
  words, optionally followed by `>&2`, `; exit 0` or a comment, among comments,
  `set`, `trap ... ERR` and a last `exit 0`. A hook that prints its skip line
  any other way (a variable, a heredoc, a pipe) still opts out in `validate.sh`
  but gets no line here. Exit 0 when nothing is found,
  1 when something is, 2 when it could not run. It does not repeat
  `harness-check.sh`, the gate.
- **`list-packets.sh [--ref <rev>] [--workpads | --all] [--ids]`** — the one rule for
  where story packets are, used by `harness-check.sh`, `harness-doctor.sh`,
  `deviations.sh`, `story-worktree.sh` and `.harness/deviation-scan`. A packet
  is `<ID>-*.md` (not `*.workpad.md`; `<ID>` as `new-story.sh` takes it, such
  as `US-007` or `BUG-001`) or `<folder>/execplan.md`, directly in
  `docs/stories/` or in an epic folder `docs/stories/epics/E<N>-<slug>/` (`E`, any number of
  digits, a dash: `E07-auth`, `E100-big`); a
  workpad is `<ID>-*.workpad.md` or `<folder>/workpad.md` there. Nothing deeper
  (`artifacts/`, bundle subfolders) and no symbolic link counts. Prints one path
  per line in byte order; `--ref` reads a git tree instead of the working tree;
  `--ids` adds a tab, the story ID, a tab and the epic (`-` for none), so a
  caller reads the ID instead of parsing the name. It also holds the one
  definition of the story-ID and epic shapes (`lp_id_shape`, `lp_epic_shape`).
  Exit 2 on wrong usage or an unreadable ref; a script that cannot run it says
  so and checks nothing.
- **`secret-scan.sh --staged | <base>..<head>`** — refuses secret-looking file
  paths (`.env*`, `id_rsa`, `*.key`, `*.pem`, `secrets/`, ...), in any letter
  case, before a commit
  (`--staged`) or a push (a range). It holds the only copy of the pattern. Exit 1
  on a match, exit 2 when there is nothing to scan (an empty or unresolvable
  range fails closed). Called by `harness-git-commit` and `harness-git-push`.
- **`commit-lint.sh --message-file <f>`** — checks a commit message before
  `git commit -F <f>`: conventional type (an optional `!` before the colon),
  subject of 72 characters or fewer, a `Why:` line, and, on a story branch, a
  scope naming that story, alone or in a comma list: `<ID>` on
  `story/<ID>-<slug>`, `<epic>-<ID>` on `story/<epic>-<ID>-<slug>`. Called by
  `harness-git-commit`; never run over a push range.

- **`scout-hook.sh`** and **`scout-enrich.py`** — optional, only where the harness was
  installed with `--with-scout`. A PostToolUse hook in `.claude/settings.json` runs
  them after a search (`grep -n`, `rg -n`, the Grep tool) and tells the agent which
  function or class encloses each hit. The hook needs Python 3.9+,
  `tree-sitter-language-pack` 2.x and its grammars, and downloads none of them.
  Where one is missing it does nothing, so it never breaks a tool call.
  - What is missing: `python scripts/scout-enrich.py --status`
  - The grammars, once per machine (about 25 MB from GitHub):
    `python scripts/scout-enrich.py --download-grammars`
  - Off for one person: set `SCOUT_ENRICH=off`.
  - Remove it: delete the entry with `scout-hook.sh` from `.claude/settings.json`,
    then both files.

This repository also has `tests/run.sh`, a regression suite for these scripts,
run by its repo-local `.harness/quick`. Neither is installed downstream.

A full run of `tests/run.sh` also traces the gate scripts and fails when a message
they can print was printed by no case and is not in its `UNTESTED_MESSAGES` list,
which gives the reason for each entry.

A project adapts validation by editing `.harness/` hooks, never these scripts.

```text
quick        format, lint, typecheck, unit tests, harness self-check
integration  backend contract and integration checks
e2e          user-visible end-to-end flows
platform     platform / shell / desktop / mobile / deployment smoke
release      full suite, log checks, and performance smoke
```

## Shell Conventions

The one statement of the conventions the shipped scripts follow. A script
points here with one comment line, `# Shell conventions: scripts/README.md.`

- Each process is slow on Git Bash, and a gate runs on every change. Use a
  bash builtin where one will do: `${p%/*}` for `dirname`, `${p##*/}` for
  `basename`, `case` or `[[ ]]` for a match. Read many files with one `awk` or
  `grep`, not one process per file or line.
- A `$( )` forks a subshell. Bash runs a lone program in it without a second
  fork only when the `$( )` holds no redirect, `|| …`, pipe or function call,
  so write `$(exec git rev-parse HEAD 2>/dev/null)`: one process, where
  `$(git rev-parse HEAD 2>/dev/null)` is two. Start the last command of a
  script with `exec` too. A helper sets a variable (such as `REPLY`) instead of
  printing for a `$( )`, and a loop's output reaches a program through a
  here-string, not a pipe.
- These two rules are stated here only. A comment at the site says what is
  particular to it (why a fallback exists, which call is made once), not that
  a process is slow or that a form saves a fork.
- A script enters the repository root from its own path with
  `case "$0" in */*) CDPATH='' cd -- "${0%/*}/.." ;; *) cd .. ;; esac`: with
  `CDPATH` exported, a bare `cd scripts/..` may enter another folder and print
  its name.
- A script that must also run under macOS `/bin/bash` (bash 3.2, as in
  `curl | bash`) claims it with the line
  `# Shell conventions: scripts/README.md (bash 3.2).` and uses no syntax of
  bash 4 or later: no `declare -A`, `-n`, `-g`, `-l` or `-u`, no `mapfile` or
  `readarray`, `coproc`, `${v,,}` or `${v^^}`, `|&`, `&>>`, `;;&`, negative
  array subscripts, `${v@Q}`, `{fd}>` descriptors, `printf '%(...)T'`,
  `wait -n`, `$BASHPID`, `$EPOCHREALTIME`, `globstar` or `lastpipe`, no
  `-v` test in `[[ ]]`, `[ ]` or `test`, and no `read -N` or `read -i`. Keep a
  list of paths in a newline-separated string instead of an associative array.
- An awk program uses only the common subset of gawk, mawk and BSD awk.

This repository's quick rung checks the `dirname`/`basename` process rule, the
root `cd` rule, the bash 3.2 rule and the common wordings of a comment that
restates the process rules (not the awk rule) with its repo-local
`tests/script-conventions.sh`, which is not installed downstream.
