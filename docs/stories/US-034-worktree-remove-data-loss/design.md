# US-034 Design

## Application Flow

`remove`, after the checks it has today:

1. Refuse when a registered worktree has the story's folder name but is on
   another branch (F3).
2. Refuse when any other registered worktree lies inside this one (F2), and name
   it. Compare whole path components, so `US-1` does not contain `US-10`.
3. Make sure no link inside the worktree can be followed (F1): unlink links that
   git does not track, or refuse and name them. Unlink only after every check
   has passed.
4. Print the ignored paths that are about to be deleted, folders collapsed, as
   `git status --ignored` gives them.
5. Delete the worktree, then the branch.

When the delete fails, the message names the folder that is left and says what
to do. A later `remove` must not report success while that folder exists (F5).

`start` refuses when the story branch is checked out in the main working tree
(F4).

## Interface Contract

Commands, arguments and exit codes stay. There are new refusals (exit 1) and new
output lines. The last `removed:` line keeps its form.

## UI / Platform Impact

Junctions exist only on Windows. Git Bash `find -type l` reports them as links
and `rm` removes only the link; both were observed in the review. Linux and
macOS symlinks must give the same result.

## Traps

- Removing a tracked symlink makes the worktree dirty, and `git worktree remove`
  then refuses. Handle only links git does not track.
- `find` must not descend through a link, and must handle any path name.
- A junction can also sit deep in an ignored folder, as `npm link` creates.
- A dangling link, and a link to a folder that itself holds links.

## Alternatives Considered

1. Refuse on every ignored file. Not chosen; see the overview's Non-Goals.
2. Delete the folder with our own `rm -rf`. Rejected: it gives up git's own
   checks, and is only as safe as its handling of links.
