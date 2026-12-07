# Garden Ledger

Weed tallies persisted across `harness-gardener` runs. The Rule of Three
counts recurrences from this file, so keep `id`s stable and never delete a
row. A pulled weed stays at `tallied`, and a retired rule moves to `retired`.

Last sweep: 8034422 (2026-12-07, US-010 dogfood)

| id | kind | count | first seen | last seen | impact | status | enforced at |
| --- | --- | --- | --- | --- | --- | --- | --- |
| l1-scan-noop-on-main | unverifiable | 1 | 2026-12-07 | 2026-12-07 | false-green gate: `.harness/deviation-scan` exits 0 on `main` with a committed `# HACK` in an undeclared `src/` file, because it resolves the story only from a `story/*` branch and stories push to `main` since US-006 | proposed | HARNESS_BACKLOG.md "deviation-scan Is a No-Op in the Push-to-Main Workflow" |
| xxx-marker-matches-placeholder | token-cost | 1 | 2026-12-07 | 2026-12-07 | `MARKER_RE` `XXX` matches the `US-XXX` template placeholder (scripts/new-story.sh:10,38,42); noise once a scan covers templates | tallied | — (tiny-lane pull filed as backlog "deviation-scan MARKER_RE Matches the US-XXX Placeholder") |
| crlf-justification-comment | justification-comment | 1 | 2026-12-07 | 2026-12-07 | 10-line comment (scripts/harness-check.sh, manifest drift block) defends the unconditional CRLF strip; a CRLF fixture would prove it instead | tallied | — |
| status-gate-prose | token-cost | 1 | 2026-12-07 | 2026-12-07 | CLAUDE.md Task Loop step 6 asks "Is the story status at the correct gate?" in prose; a `done` packet whose `## Evidence` still reads "Pending" is checkable | tallied | — |

`count`: distinct locations (files, plus later sweeps that find it again); repeats inside one file in one sweep count once
`kind`: workaround | justification-comment | nondeterministic | unverifiable | token-cost
`status`: tallied | proposed (promotion filed, not yet shipped) | promoted-structure | promoted-L0 | promoted-L1 | promoted-skill | promoted-prose | retired
