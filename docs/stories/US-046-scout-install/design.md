# Design

## Domain Model

- **Scout files**: `scripts/scout-enrich.py` (exists) and `scripts/scout-hook.sh`
  (new, the wrapper that `settings.json` calls). They are optional files: listed in
  the installer apart from the main manifest.
- **Registration**: one `PostToolUse` entry in the target's `.claude/settings.json`.
  It is present when any `PostToolUse` hook command contains `scripts/scout-hook.sh`.
- **Scout is installed** in a target when `scripts/scout-hook.sh` exists there.

## Application Flow

| Run | Scout files | `.claude/settings.json` |
| --- | --- | --- |
| no option | not touched, not mentioned | not touched |
| `--with-scout` (with any mode) | installed by that mode's normal rules | entry added if it is not there |
| `--update`, scout installed | refreshed by the normal update rules | not touched |
| `--update`, scout not installed | not touched | not touched |
| `--dry-run` with any of these | reported only | reported only |

With `--with-scout` everything that can refuse is checked before the first write:
a working Python 3.9+ and a `settings.json` that can be merged.

`--update` leaves the registration alone, so a project that removed the entry keeps
it removed.

## Interface Contract

The entry:

```json
{
  "matcher": "Grep|Bash",
  "hooks": [
    {
      "type": "command",
      "shell": "bash",
      "command": "f=\"${CLAUDE_PROJECT_DIR}/scripts/scout-hook.sh\"; [ ! -f \"$f\" ] || bash \"$f\"",
      "timeout": 10
    }
  ]
}
```

Shell form, because in exec form `bash` on Windows can resolve to the WSL launcher
in `System32`. The file test keeps a branch without the harness quiet.

The wrapper `scripts/scout-hook.sh`:

- reads the payload from stdin; for a Bash call whose payload has no `grep` or `rg`
  it exits 0 at once, without starting Python;
- finds an interpreter (`python3`, `python`, `py`; on Windows `py` first) that really
  runs, since a Windows Store alias is on `PATH` and does not;
- always exits 0, and prints nothing or the JSON of `scout-enrich.py`.

The merge of `settings.json`:

- adds the entry at the end of `hooks.PostToolUse`, creating the missing levels;
- inserts the entry as text, in the indentation and line ending of the file, so
  everything else stays as it is (only blank space inside an empty `{}` or `[]` can
  go); then parses the result and compares it
  with the original plus the entry;
- backs up the file first, like every other replaced file;
- running it again changes nothing;
- refuses, before anything is written, a file that is not valid JSON, has a repeated
  key, is not an object, holds another type at `hooks` or `hooks.PostToolUse`,
  cannot be written, or is a link; the same for a `.claude` that is a link. The message names the problem and what to do.

The status at the end is one of: active; the language pack is missing; its grammars
are missing. The last two print the command that fixes it. Nothing is downloaded.
Both scripts also stop the Windows launcher `py` from installing a Python by itself
(`PYTHON_MANAGER_AUTOMATIC_INSTALL=false`), and no file of the project can run in
place of a standard Python module.
The state comes from `scout-enrich.py --status`; `--download-grammars`, which only a
person runs, fetches the grammars.

## Data Model

None. `.claude/settings.json` belongs to the project.

## UI / Platform Impact

Windows (Git Bash) and Linux. `scripts/scout-hook.sh` gets a `text eol=lf` rule in
the managed `.gitattributes` block where scout is installed.

## Observability

Each step is logged like the installer's other steps (`created`, `merged`, `skip`).

## Alternatives Considered

1. Always register the hook. Rejected: it runs after every Bash call and needs
   Python and about 25 MB of grammars, which not every project wants.
2. `.claude/settings.local.json`. Rejected: it is ignored by git, so each member of a
   team and each new worktree would have to install again.
3. Parse, add the entry and write the whole file again. Rejected while implementing:
   it would reformat the project's file (compact lists, spacing), which breaks "keep
   everything else".
4. `jq` for the merge. Rejected: often not installed, while the hook needs Python
   anyway.
