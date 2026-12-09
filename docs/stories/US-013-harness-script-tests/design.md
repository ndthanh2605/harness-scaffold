# Design

## Domain Model

No product domain. Three artifacts:

- **Regression case**: a bash function `case_<name>` in `tests/run.sh`. It
  builds a fixture in its own temp dir, runs one script, and asserts on the
  exit code and output.
- **Secret-file pattern**: one extended regex, matched against the paths a
  commit or push would add. It lives only in `scripts/secret-scan.sh`.
- **Commit message rules**: conventional type, subject length, and a `Why:`
  line. They live only in `scripts/commit-lint.sh`.

## Application Flow

Commit (`harness-git-commit`):

1. `git status`, stage files explicitly, review `git diff --staged` (as
   today).
2. `bash scripts/secret-scan.sh --staged`. A non-zero exit stops the commit.
   The scan runs after staging because before staging there is nothing to
   scan. The glob list in step 1 is replaced by a pointer to the script.
3. Plan-deviation self-check (as today).
4. Write the message to `MSG="$(mktemp)"`, then `bash scripts/commit-lint.sh
   --message-file "$MSG"`. A non-zero exit means fix the message and re-lint.
   The file comes from `mktemp`, not the git dir, because concurrent sessions
   share this working tree.
5. `git commit -F "$MSG"`, then `git log -1 --oneline`.

Push (`harness-git-push`):

- Step 3 still computes `BASE`. Step 4 becomes `bash scripts/secret-scan.sh
  "$BASE..HEAD"`. With an empty `BASE` the range reads `..HEAD`, which lists
  no commits, so the script exits 2 and the push stops. The fail-closed rule
  moves from prose into the script.

## Interface Contract

### `scripts/secret-scan.sh`

```text
secret-scan.sh --staged       scan paths the index adds or changes
                              (git diff --cached --name-only -z --diff-filter=d)
secret-scan.sh <a>..<b>       scan paths every commit in the range adds or changes
                              (git log --root -m --name-only -z --format= --diff-filter=d <a>..<b>)

every git call above runs as: git -c log.diffMerges=separate -c diff.relative=false ...
```

| Exit | Meaning | Output |
| --- | --- | --- |
| 0 | no path matches | `ok: secret-scan: <N> path(s) checked, no secret-file match.` |
| 1 | one or more paths match | one `FAIL: <path> ...` line per hit, each with its fix |
| 2 | usage error, nothing staged, range without `..`, unresolvable range, or a range that lists no commits | `Error: ...` with the fix |

- Pattern (the human approved the widening on 2026-12-08; see workpad D1):

  ```text
  (\.env([./]|$)|(^|/)\.env[^/]*$|id_rsa|\.(key|pem|p12|crt|secret)$|(^|/)secrets/)
  ```

  This is the old push regex with one added alternative,
  `(^|/)\.env[^/]*$`, which covers the commit glob `.env*` on a file's
  basename. It matches every path the old regex matched.
- D4 (ratified 2026-12-08, after the supervise run):
  - Paths are read NUL-separated (`-z`) and matched one by one with bash
    `[[ =~ ]]`. git C-quotes names containing `"`, `\`, a tab, or a newline
    even with `core.quotepath=false`, and a quoted name would slip past the
    `$`-anchored alternatives. No `grep` is involved, so there is no exit-1
    or exit-2 branch to mishandle.
  - Range mode lists each commit's paths, merges against every parent
    (`-m`). A file added in one commit and deleted in a later one is still
    pushed in history, so it is a hit.
  - Deletions are never a hit (`--diff-filter=d`), so `git rm --cached
    <file>`, the fix the scan recommends, passes. A range or index whose only
    changes are deletions passes with `0 path(s) checked`: every commit was
    read and none adds a file.
- D5 (ratified 2026-12-08, after the second supervise run): a user's git
  config must not narrow the listing. `log.diffMerges=off` would hide merge
  diffs despite `-m`, `log.showRoot=false` would hide a root commit, and
  `diff.relative=true` would hide paths outside the current directory. The
  script pins `log.diffMerges=separate` and `diff.relative=false` with `-c`,
  and passes `--root`, which overrides `log.showRoot`.
- Known limit (not changed): the pattern is case-sensitive, so `.ENV` and
  `X.PEM` are not matched, as with the old regex. Recorded in
  `docs/HARNESS_BACKLOG.md`.

### `scripts/commit-lint.sh`

```text
commit-lint.sh --message-file <f>
```

| Exit | Meaning |
| --- | --- |
| 0 | message passes |
| 1 | one or more rules fail; one `FAIL: ...` line per rule, each stating the fix |
| 2 | usage error, missing file, or empty message |

Rules (trailing `\r` is stripped first, so a CRLF file lints the same):

1. Subject (line 1) matches
   `^(feat|fix|docs|refactor|test|chore)(\([^)]+\))?: [^ ]`.
2. Subject is 72 characters or fewer. It counts characters, not bytes: UTF-8
   continuation bytes are deleted with `LC_ALL=C tr -d '\200-\277'` before
   `wc -c`. This works on any locale; Git Bash `grep` miscounts `🤖`.
3. A line after the subject matches `^Why: [^ ]`.

A `🤖` line or a `Co-Authored-By` trailer is neither required nor rejected.

### `tests/run.sh`

- Runs under `set -euo pipefail` with `trap ... ERR` that prints the failing
  line.
- Builds one base copy of the working tree with `git ls-files -co
  --exclude-standard`, so uncommitted changes are tested. Each case copies the
  base into its own `mktemp -d` and runs `git init` there with `core.autocrlf
  false`. It never writes to the repository tree.
- Prints `ok: <case>` or `FAIL: <case>: expected <...>, got <...>`. Exit 1 if
  any case failed, otherwise 0.
- `TESTS_ONLY=<case>` runs one case, used for the AC5 mutation log.

CRLF case: on Git Bash, MSYS gawk strips `\r` when it reads a file, so
reverting `8ea0076` cannot fail there (checked 2026-12-08). The case puts a
shim `awk` on `PATH` that runs the real awk with `-v BINMODE=3`. That keeps
`\r` in MSYS gawk, which is what Linux awk does anyway, and has no effect on
other awks. With the shim, the reverted manifest parse captures nothing and the
case fails as intended.

## Data Model

None.

## UI / Platform Impact

- Consumer repos receive `scripts/secret-scan.sh` and `scripts/commit-lint.sh`
  and the two shorter skills. Both scripts are bash + git + coreutils only.
- Git Bash on Windows is the development platform. `BINMODE=3` and character
  counting are the two platform-sensitive points, and both are covered above.

## Observability

Every failing exit prints its reason and a fix (`.harness/README.md` hook
contract). The push skill records the pushed range in Evidence (unchanged).

## Alternatives Considered

1. Keep the regex byte-identical. Rejected by the human on 2026-12-08: the
   commit step would then miss `.envrc` and `.env_local`, which weakens it.
2. Lint every commit in the push range. Rejected by the US-014 decision:
   other sessions' commits would block the push.
3. bats or shunit2 for the suite. Rejected: new dependency.
4. Store the commit draft in `.git/`. Rejected: concurrent sessions share the
   git dir.
5. Fail closed when a range adds no path at all (supervise suggestion).
   Rejected: a deletion-only push is the remedy for a leaked file and must
   not be blocked; the range is still read commit by commit.
