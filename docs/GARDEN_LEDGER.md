# Garden Ledger

Weed tallies persisted across `harness-gardener` runs. The Rule of Three
counts recurrences from this file, so keep `id`s stable and never delete a
row. A pulled weed stays at `tallied`, and a retired rule moves to `retired`.

Last sweep: 80f07b7 (2026-12-09, diff 1f6d379...80f07b7: US-012, US-014, US-013)

| id | kind | count | first seen | last seen | impact | status | enforced at |
| --- | --- | --- | --- | --- | --- | --- | --- |
| l1-scan-noop-on-main | unverifiable | 1 | 2026-12-07 | 2026-12-07 | false-green gate: `.harness/deviation-scan` exits 0 on `main` with a committed `# HACK` in an undeclared `src/` file, because it resolves the story only from a `story/*` branch and stories push to `main` since US-006 | promoted-L1 | `.harness/deviation-scan.example` story + base resolution (US-011) |
| xxx-marker-matches-placeholder | token-cost | 1 | 2026-12-07 | 2026-12-07 | `MARKER_RE` `XXX` matches the `US-XXX` template placeholder (scripts/new-story.sh:10,38,42); noise once a scan covers templates | tallied | — (pulled in US-011: `MARKER_RE` no longer matches `US-XXX`) |
| crlf-justification-comment | justification-comment | 1 | 2026-12-07 | 2026-12-07 | 10-line comment (scripts/harness-check.sh, manifest drift block) defends the unconditional CRLF strip; a CRLF fixture would prove it instead | promoted-test | `tests/run.sh` case_crlf_manifest_and_packet; comment cut to one line (US-013) |
| status-gate-prose | token-cost | 1 | 2026-12-07 | 2026-12-07 | CLAUDE.md Task Loop step 6 asks "Is the story status at the correct gate?" in prose; a `done` packet whose `## Evidence` still reads "Pending" is checkable | tallied | — |
| silent-exit-under-pipefail | unverifiable | 1 | 2026-12-07 | 2026-12-07 | a shell gate exits non-zero with no message under `set -euo pipefail` (`[ test ] && cmd` ending a loop; `head` closing a pipe → rc 141; a failing `find` in a pipeline); found 3× in `.harness/deviation-scan.example` during US-011, all fixed before push | tallied | — (pulled 2026-12-07, tiny lane: every shipped `.harness/*.example` carries a top-level `trap ... ERR` that prints the failing line; explicit exits already print) |
| platform-masked-defect | unverifiable | 2 | 2026-11-01 | 2026-12-09 | a defect passes green on Windows Git Bash because MSYS hides it: MSYS gawk strips `\r` on read (scripts/harness-check.sh: `8ea0076`, then the CRLF `## Status` parse defect D2 in US-013), and MSYS bash drops a trailing `\r` in `$(...)` (scripts/commit-lint.sh: mutation `AC9-crlf` survived). D2 was a real shipped defect | promoted-L0 | `.github/workflows/quick.yml` runs `validate.sh quick` on `ubuntu-latest` on every push to `main` (US-018; red on an injected defect, run 48481669276); plus `tests/run.sh` CR-preserving awk shim (`BINMODE=3`) in case_crlf_manifest_and_packet |
| redundant-guard-masks-mutation | unverifiable | 1 | 2026-12-08 | 2026-12-09 | two layers guard one rule, so a mutation of either layer survives (scripts/secret-scan.sh: the `log.showRoot=true` pin behind `--root`, mutation `D5-root-unpinned`; the rev-list guard behind the empty-range guard, mutation `AC8-unresolvable`) | tallied | — (pulled in US-013: pin dropped; case asserts the rev-list guard's own message) |
| comment-asserts-behavior | justification-comment | 2 | 2026-12-09 | 2026-12-09 | a comment asserts behaviour a test should own: scripts/secret-scan.sh:14-21 restates what the secret_scan_* cases already prove; scripts/harness-check.sh:153-159 claims `Decision 12345` and `ADR 2026` are not citations and the regex is BSD-portable, with no fixture for either. Same pattern as `crlf-justification-comment` | tallied | — |

`count`: distinct locations (files, plus later sweeps that find it again); repeats inside one file in one sweep count once
`kind`: workaround | justification-comment | nondeterministic | unverifiable | token-cost
`status`: tallied | proposed (promotion filed, not yet shipped) | promoted-structure | promoted-L0 | promoted-L1 | promoted-test | promoted-invariant | promoted-skill | promoted-prose | retired
