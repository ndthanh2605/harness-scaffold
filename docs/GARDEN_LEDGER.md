# Garden Ledger

Weed tallies persisted across `harness-gardener` runs. The Rule of Three
counts recurrences from this file, so keep `id`s stable and never delete a
row. A pulled weed stays at `tallied`, and a retired rule moves to `retired`.

Last sweep: 1f6d379 (2026-12-07, US-011 diff 51833d9...HEAD)

| id | kind | count | first seen | last seen | impact | status | enforced at |
| --- | --- | --- | --- | --- | --- | --- | --- |
| l1-scan-noop-on-main | unverifiable | 1 | 2026-12-07 | 2026-12-07 | false-green gate: `.harness/deviation-scan` exits 0 on `main` with a committed `# HACK` in an undeclared `src/` file, because it resolves the story only from a `story/*` branch and stories push to `main` since US-006 | promoted-L1 | `.harness/deviation-scan.example` story + base resolution (US-011) |
| xxx-marker-matches-placeholder | token-cost | 1 | 2026-12-07 | 2026-12-07 | `MARKER_RE` `XXX` matches the `US-XXX` template placeholder (scripts/new-story.sh:10,38,42); noise once a scan covers templates | tallied | — (pulled in US-011: `MARKER_RE` no longer matches `US-XXX`) |
| crlf-justification-comment | justification-comment | 1 | 2026-12-07 | 2026-12-07 | 10-line comment (scripts/harness-check.sh, manifest drift block) defends the unconditional CRLF strip; a CRLF fixture would prove it instead | promoted-test | `tests/run.sh` case_crlf_manifest_and_packet; comment cut to one line (US-013) |
| status-gate-prose | token-cost | 1 | 2026-12-07 | 2026-12-07 | CLAUDE.md Task Loop step 6 asks "Is the story status at the correct gate?" in prose; a `done` packet whose `## Evidence` still reads "Pending" is checkable | tallied | — |
| silent-exit-under-pipefail | unverifiable | 1 | 2026-12-07 | 2026-12-07 | a shell gate exits non-zero with no message under `set -euo pipefail` (`[ test ] && cmd` ending a loop; `head` closing a pipe → rc 141; a failing `find` in a pipeline); found 3× in `.harness/deviation-scan.example` during US-011, all fixed before push | tallied | — (pulled 2026-12-07, tiny lane: every shipped `.harness/*.example` carries a top-level `trap ... ERR` that prints the failing line; explicit exits already print) |

`count`: distinct locations (files, plus later sweeps that find it again); repeats inside one file in one sweep count once
`kind`: workaround | justification-comment | nondeterministic | unverifiable | token-cost
`status`: tallied | proposed (promotion filed, not yet shipped) | promoted-structure | promoted-L0 | promoted-L1 | promoted-test | promoted-invariant | promoted-skill | promoted-prose | retired
