#!/usr/bin/env bash
#
# wsl-gate.sh — run a validation rung inside WSL on a copy of this checkout.
#
# Usage: wsl-gate.sh [rung]     rung defaults to quick (see scripts/validate.sh)
#
# Repo-local; not shipped. On the maintainer's Windows machine every Windows
# process (Git Bash or cmd.exe) leaks kernel handles into the System process
# until a reboot, and starts in about 150 ms. Processes inside WSL2 are Linux
# processes: they leak nothing and start about 18 times faster (US-068).
#
# The copy holds the current branch's history (a git bundle, so it works from a
# worktree whose .git file points at a Windows path) plus every uncommitted
# change: staged, unstaged, deleted, and untracked files that are not ignored.
# It lives on WSL's own file system and is deleted afterwards.
#
# Here it is the push gate (docs/ROADMAP.md, Resume Checklist step 1). The full
# Git Bash run still happens once at phase close, and Linux CI on every push:
# CRLF, cygpath and NTFS behaviour are only proved on Windows.
#
# Env:
#   WSL_GATE_DISTRO=<name>  run in this distro (default: WSL's default distro)
#   WSL_GATE_KEEP=1         keep the copy and print its path
#   TESTS_JOBS=<n>          passed through to the rung
#
# Exit: the rung's exit code once it has started; 2 when it never started
# (wsl.exe missing, WSL failed to start, or the copy failed). Never a pass for a
# rung that did not run.
#
set -euo pipefail

rung="${1:-quick}"

not_run() {  # $1 = cause
  printf 'wsl-gate: FAIL — %s. The rung did not run; run it in Git Bash instead: bash scripts/validate.sh %s\n' "$1" "$rung" >&2
  exit 2
}

command -v wsl.exe >/dev/null 2>&1 || not_run "wsl.exe is not on PATH (this script is for Windows with WSL installed)"
root="$(git rev-parse --show-toplevel 2>/dev/null)" || not_run "not inside a git work tree"
CDPATH='' cd -- "$root"

xfer="$(mktemp -d)" || not_run "could not make the transfer folder (mktemp -d failed)"
trap 'rm -rf "$xfer"' EXIT

branch="$(git symbolic-ref -q --short HEAD || true)"
if [ -n "$branch" ]; then
  git bundle create -q "$xfer/repo.bundle" "refs/heads/$branch" 2>/dev/null || not_run "git bundle failed"
else
  git bundle create -q "$xfer/repo.bundle" HEAD 2>/dev/null || not_run "git bundle failed"
fi

# Changed files that still exist, untracked files that are not ignored, and
# deletions, all NUL-separated and relative to the top level. --no-renames: a
# staged rename must list its old path as deleted, not hide it.
git diff --no-renames --name-only -z --diff-filter=d HEAD > "$xfer/changed" \
  || not_run "git diff could not list the changed files"
git ls-files -o --exclude-standard -z > "$xfer/untracked" \
  || not_run "git ls-files could not list the untracked files"
git diff --no-renames --name-only -z --diff-filter=D HEAD > "$xfer/deleted" \
  || not_run "git diff could not list the deleted files"
cat "$xfer/changed" "$xfer/untracked" > "$xfer/overlay.list" \
  || not_run "could not write the overlay file list"
if [ -s "$xfer/overlay.list" ]; then
  tar -cf "$xfer/overlay.tar" --null -T "$xfer/overlay.list" || not_run "tar of the uncommitted files failed"
fi
count() { tr -cd '\0' < "$1" | wc -c | tr -d ' '; }
printf 'wsl-gate: %s at %s, plus %s changed, %s untracked, %s deleted file(s); running validate.sh %s in WSL\n' \
  "${branch:-detached HEAD}" "$(git rev-parse --short HEAD)" \
  "$(count "$xfer/changed")" "$(count "$xfer/untracked")" "$(count "$xfer/deleted")" "$rung"

# Runs inside WSL. $1 = the transfer folder as a Windows path, $2 = rung,
# $3 = branch (empty when detached). Touches "started" just before the rung,
# so the caller can tell a rung failure from a setup failure.
IFS= read -r -d '' inner <<'INNER' || true
set -euo pipefail
xfer="$(wslpath -u "$1")"
work="$(mktemp -d)"
if [ -n "${WSL_GATE_KEEP:-}" ]; then
  echo "wsl-gate: keeping the copy at $work/repo"
else
  trap 'rm -rf "$work"' EXIT
fi
if [ -n "$3" ]; then
  git clone -q -b "$3" "$xfer/repo.bundle" "$work/repo"
else
  git -c advice.detachedHead=false clone -q "$xfer/repo.bundle" "$work/repo"
fi
CDPATH='' cd -- "$work/repo"
if [ -f "$xfer/overlay.tar" ]; then tar -xf "$xfer/overlay.tar"; fi
if [ -s "$xfer/deleted" ]; then xargs -0 rm -f -- < "$xfer/deleted"; fi
: > "$xfer/started"
rc=0
bash scripts/validate.sh "$2" || rc=$?
exit "$rc"
INNER

envs=()
[ -z "${TESTS_JOBS:-}" ] || envs+=("TESTS_JOBS=$TESTS_JOBS")
[ -z "${WSL_GATE_KEEP:-}" ] || envs+=("WSL_GATE_KEEP=$WSL_GATE_KEEP")
distro=()
[ -z "${WSL_GATE_DISTRO:-}" ] || distro=(-d "$WSL_GATE_DISTRO")
xfer_arg="$xfer"
if command -v cygpath >/dev/null 2>&1; then xfer_arg="$(cygpath -w "$xfer")"; fi

rc=0
# wsl.exe writes its own errors in UTF-16; drop the NULs so they read as text.
MSYS_NO_PATHCONV=1 wsl.exe "${distro[@]}" -e env "${envs[@]}" bash -c "$inner" wsl-gate "$xfer_arg" "$rung" "$branch" 2>&1 \
  | tr -d '\000' || rc="${PIPESTATUS[0]}"
[ -e "$xfer/started" ] || not_run "WSL did not start, or the copy failed before the rung (wsl.exe exit $rc; its output is above)"
exit "$rc"
