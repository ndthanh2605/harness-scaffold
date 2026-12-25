# US-065 Design

## Domain Model

No change.

## Application Flow

In `cmd_remove`, after the landed check and the lock/submodule/link checks, and
before `refuse_unseen_junctions` and `find_links`:

1. `refuse_worktree_refs "$WT"` — `git -C "$WT" for-each-ref refs/worktree/`;
   every ref that is not an ancestor of `$MAIN` (or cannot be checked) is
   collected; one or more → refuse, naming them.
2. `refuse_mounts "$WT"` — skipped on Git Bash/Cygwin. Reads mount points from
   `/proc/self/mountinfo` (field 5, `\ooo` decoded), else from `mount`. A mount
   point equal to or under the worktree's real path (`pwd -P`) → refuse. The
   device-number comparison is not used: a bind mount on the same file system
   has the same device.
3. On Windows a mounted volume folder is a reparse point; the existing
   PowerShell walk already names it. Its message now also gives the
   `mountvol '<path>' /d` fix.

## Interface Contract

- New refusals, exit 1, before any deletion. Messages name the path or refs and
  the fix. No new option, no new env variable.

## Data Model

None.

## UI / Platform Impact

Linux reads `/proc/self/mountinfo`; macOS/BSD fall back to `mount`. One extra
process (awk or mount) per `remove` with a worktree. Windows: unchanged path.

## Observability

Refusal messages only.

## Alternatives Considered

- Unmount automatically: needs privileges and can hide a user's live mount.
- Copy `refs/worktree/*` to branches automatically: invents branch names the
  user never chose; refusing with the commands is clearer.
- Refuse any non-empty `refs/worktree/`: blocks on refs that hold nothing at
  risk; the ancestor check is cheap.
