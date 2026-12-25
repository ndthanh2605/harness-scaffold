# Stories

Stories are work packets. They turn product intent into bounded implementation
and validation work.

No story packets are active yet.

## Normal Story

Use `docs/templates/story.md` for normal feature work.

Suggested path:

```text
docs/stories/epics/E01-domain-name/US-001-short-story-title.md
```

A normal story packet may also sit directly at the root of `docs/stories/`
(`docs/stories/US-001-short-story-title.md`) when no epic grouping exists yet.
Both locations are checked by `scripts/harness-check.sh`.

Because `<ID>-*.md` (such as `US-*.md`, except `*.workpad.md`) is reserved
for story packets in those two locations, supporting material for a story —
findings, notes, exports — goes under `artifacts/` instead of beside the packet:

```text
docs/stories/epics/E01-domain-name/artifacts/US-001-findings.md
docs/stories/artifacts/US-001-findings.md
```

## High-Risk Story

Use `docs/templates/high-risk-story/` when the feature intake classifies work as
high-risk.

Suggested path:

```text
docs/stories/epics/E02-risky-domain/US-007-risky-story-title/
  execplan.md
  overview.md
  design.md
  validation.md
```

## Status Flow

```text
planned -> in_progress -> implemented
                  |
                  v
               changed
                  |
                  v
               retired
```
