# Design

## Domain Model

- **Secret-file pattern**: the extended regex `SECRET_PATH_RE` in
  `scripts/secret-scan.sh`, unchanged by this story:

  ```text
  (\.env([./]|$)|(^|/)\.env[^/]*$|id_rsa|\.(key|pem|p12|crt|secret)$|(^|/)secrets/)
  ```

- **Match rule (new)**: a path `p` is a hit when `${p,,}` (bash lowercase
  expansion) matches the pattern, with the script running under `LC_ALL=C`
  so the fold maps only `A-Z` to `a-z`. Every alternative is lowercase
  ASCII, so the set of hits is `{p : ascii_lowercase(p) matched before}`.

## Application Flow

Unchanged except for `export LC_ALL=C` after `set -euo pipefail` and one
line in the match loop of `scripts/secret-scan.sh`:

```bash
if [[ "${p,,}" =~ $SECRET_PATH_RE ]]; then
```

Deduplication (`seen`), counting and the `FAIL:` messages keep using `p`, the
path as git lists it. Both modes (`--staged`, `<a>..<b>`) share this loop, so
both change together.

## Interface Contract

The US-013 contract of `scripts/secret-scan.sh` (`docs/stories/
US-013-harness-script-tests/design.md` → Interface Contract) holds, with one
change: the "Known limit" bullet no longer applies. Paths are matched
case-insensitively. Exit codes, usage and output formats are unchanged.

## Data Model

None.

## UI / Platform Impact

- Locale: `${p,,}` follows the shell's locale. Without the pin, a glibc
  Turkish locale (`tr_TR.UTF-8`) lowercases `I` to dotless `ı`, so `ID_RSA`
  would be missed, and a UTF-8 locale folds non-ASCII letters (`İ` U+0130 →
  `i`, Kelvin sign U+212A → `k`) into hits that are not ASCII case variants.
  `LC_ALL=C` makes the fold ASCII-only and identical on every machine. In
  the C locale the regex works on bytes, so non-ASCII paths still match
  their ASCII parts; the script parses no git message text, so English git
  messages change nothing. Found by the fresh `harness-supervise` run.
- `${p,,}` needs bash 4. The script already needs bash 4 (`declare -A`), so
  the floor does not move.
- Consumer repositories get the new behavior on their next
  `install-harness.sh` run. A consumer with a committed `X.PEM` sees its next
  push range fail only if that range adds or changes the file again; history
  already pushed is not rescanned.

## Observability

A new hit prints the same `FAIL: <path> matches a secret-file pattern ...`
line as an old hit, naming the path in its original case.

## Alternatives Considered

1. **Lowercase the pattern or add `[Ee][Nn][Vv]` classes.** Rejected: the
   pattern string must stay identical so it is a visible superset of the old
   push regex (`case_secret_scan_superset_of_old_regex`).
2. **`shopt -s nocasematch`.** Works for `[[ =~ ]]` too, but it is global
   shell state: it would also change any later `[[ == ]]` or `case` in the
   script, so a future edit could change behavior silently. `${p,,}` is local
   to the one comparison that needs it.
3. **`grep -i`.** Rejected: US-013 D4 moved matching into bash `[[ =~ ]]` on
   NUL-separated paths so no `grep` exit codes or quoting are involved.
