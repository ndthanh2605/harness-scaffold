# 0011 The Scout Hook Is Opt-In, and the Installer Edits settings.json

Date: 2026-12-23

## Status

Accepted — 2026-12-23, by the human, before US-046 was implemented.

## Context

US-042 delivered a hook that names the function or class around each search hit.
To reach a consumer repository it needs an entry in `.claude/settings.json`, a file
the project owns and shares through git. Until now the installer never touched it.
The hook runs after every Grep and Bash call and needs Python, a language pack and
about 25 MB of grammars from GitHub.

## Decision

1. The hook is installed only with `--with-scout`. `--update` refreshes its files
   where they are installed and never edits `settings.json` on its own.
2. The installer may add one entry to `.claude/settings.json`. It backs the file up,
   inserts text without changing any other content, and compares the parsed result with
   the original. If that is not possible it stops before its first write.
3. Neither the installer nor the hook downloads anything. The installer prints the
   commands for what is missing.
4. The hook is silent and exits 0 wherever something is missing, because the entry
   also reaches people who never installed it.

## Alternatives Considered

1. Register it in every install, as the backlog item first proposed. Rejected: a cost
   on every Bash call and a Python dependency that not every project wants.
2. `.claude/settings.local.json`. Rejected: ignored by git, so every person and every
   worktree would have to install again.
3. Print the entry and let the person paste it. Rejected: safe, but easy to get wrong
   on Windows, where `bash` can resolve to the WSL launcher.

## Consequences

Positive:

- An install without the option is unchanged.
- One person turns the hook on for the whole repository.

Tradeoffs:

- Each person still installs the pack and grammars once per machine.
- Removing the hook is manual (`scripts/README.md`).
- On Windows the hook adds about 0.1 s to a Bash call that is not a search.
