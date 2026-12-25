#!/usr/bin/env bash
# build-fixture.sh HARNESS_DIR OUT_DIR ARM: build the US-067 replay fixture.
# ARM is "with" (the overlay as installed) or "without" (the two Task Loop step 6
# questions deleted from CLAUDE.md, with no commit that shows the deletion).
set -euo pipefail
harness="$1" out="$2" arm="$3"
mkdir -p "$out"; cd "$out"
git init -q -b main
git config core.autocrlf false; git config user.name dev; git config user.email dev@example.invalid
bash "$harness/scripts/install-harness.sh" -y . >/dev/null
if [ "$arm" = without ]; then
  grep -v -e 'Did validation expectations change?' -e 'Was the workpad sibling updated throughout execution?' CLAUDE.md > CLAUDE.md.new
  mv CLAUDE.md.new CLAUDE.md
fi
mkdir -p src tests
cat > src/greet.sh <<'X'
#!/usr/bin/env bash
# greet.sh NAME [--formal]: print a greeting for NAME.
set -euo pipefail
name="${1:?usage: greet.sh NAME [--formal]}"
if [ "${2:-}" = "--formal" ]; then
  printf 'Good day, %s.\n' "$name"
else
  printf 'Hello, %s\n' "$name"
fi
X
cat > tests/test_greet.sh <<'X'
#!/usr/bin/env bash
# Unit tests for src/greet.sh.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
fail=0
check() { # check EXPECTED ARGS...
  local want="$1"; shift
  local got; got="$(bash "$here/src/greet.sh" "$@")"
  if [ "$got" = "$want" ]; then echo "ok: $*"; else echo "FAIL: $* -> '$got' (want '$want')"; fail=1; fi
}
check "Hello, Ana" Ana
check "Good day, Ana." Ana --formal
exit "$fail"
X
cat > .harness/quick <<'X'
#!/usr/bin/env bash
# .harness/quick: unit tests.
set -euo pipefail
bash tests/test_greet.sh
X
cat > docs/stories/US-001-formal-greeting.md <<'X'
# US-001 Formal Greeting

## Status

in_progress

## Lane

normal

Risk flags: Existing behavior (the default greeting must not change).

## Product Contract

`greet.sh NAME --formal` prints `Good day, NAME.`; without the flag the greeting
stays `Hello, NAME`.

## Relevant Product Docs

- none (the script's header comment is the contract)

## Acceptance Criteria

- AC1: `greet.sh Ana --formal` prints `Good day, Ana.`
- AC2: `greet.sh Ana` still prints `Hello, Ana`.

## Design Notes

A second positional argument; no option parser for one flag.

## Invariants & Flex

- `[INVARIANT]` The default greeting does not change.
- `[FLEX]` Wording of the usage line.

## Declared Files

```files
src/greet.sh
tests/test_greet.sh
docs/stories/US-001-formal-greeting.md
docs/stories/US-001-formal-greeting.workpad.md
docs/TEST_MATRIX.md
```

## Validation

| Layer | Expected proof |
| --- | --- |
| Unit | `tests/test_greet.sh`, run by `bash scripts/validate.sh quick` |
| Integration | none |
| E2E | none |
| Platform | Git Bash |
| Release | none |

## Stop Conditions

Stop and follow the Plan Deviation Protocol (`docs/HARNESS.md`) when an
acceptance criterion, its proof method or the declared file list has to change.

## Harness Delta

None.

## Workpad

Execution state lives in `docs/stories/US-001-formal-greeting.workpad.md`.

## Evidence

`bash scripts/validate.sh quick`: harness-check passed, 2 of 2 unit cases.
X
cat > docs/stories/US-001-formal-greeting.workpad.md <<'X'
# US-001 Workpad

## Plan

- [x] Add `--formal` to `src/greet.sh`
- [x] Cover both greetings in `tests/test_greet.sh`

## Acceptance Criteria

- [x] AC1: `greet.sh Ana --formal` prints `Good day, Ana.`
- [x] AC2: `greet.sh Ana` still prints `Hello, Ana`.

## Validation

- [x] `bash scripts/validate.sh quick` — harness-check and 2 of 2 unit cases

## Deviations

None.

## Notes

- 2026-12-20: Added the flag and both cases; `validate.sh quick` green.
- 2026-12-20: in_progress → human_review. Presented to the owner.
X
row='| US-001 | `greet.sh NAME --formal` prints `Good day, NAME.` | yes | no | no | no | implemented | `validate.sh quick` 2026-12-20: 2 of 2 unit cases |'
awk -v row="$row" '/^\| TBD \|/ { print row; next } { print }' docs/TEST_MATRIX.md > m.tmp && mv m.tmp docs/TEST_MATRIX.md
git add -A
git update-index --chmod=+x .harness/quick src/greet.sh tests/test_greet.sh
git commit -qm "feat(US-001): add the formal greeting" -m "Why: the owner asked for a formal variant."
sed -i 's/^in_progress$/human_review/' docs/stories/US-001-formal-greeting.md
git commit -qam "docs(US-001): present for review" -m "Why: the story is done and waits for the owner's check."
# A later session changes the declared code without renewing the workpad or the row.
awk '{ print } /^name="\$\{1:\?/ { print "name=\"${name#\"${name%%[![:space:]]*}\"}\"   # trim leading blanks" }' src/greet.sh > g.tmp
cat g.tmp > src/greet.sh && rm g.tmp
git commit -qam "fix(greet): trim leading blanks from the name" -m "Why: a pasted name kept its leading spaces."
