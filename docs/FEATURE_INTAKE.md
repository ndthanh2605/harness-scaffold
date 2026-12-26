# Feature Intake

Every implementation prompt enters the intake gate before code changes. A new
project spec also enters through this gate before it becomes product docs,
stories, or implementation work.

The human does not need to classify risk. The harness does.

## Intake Flow

```text
User prompt
    |
    v
Classify input type
    |
    v
Restate as work item
    |
    v
Find affected product docs and stories
    |
    v
Run risk checklist
    |
    v
Choose lane: tiny, normal, or high-risk
(normal may be auto, where the repository opts in)
```

## Input Types

Use the input type to decide where the work should land before choosing the risk
lane.

| Type | Use when | Typical artifact |
| --- | --- | --- |
| New spec | Turning a user-provided project spec into harness-ready docs | Product docs, candidate epics, decisions |
| Spec slice | Implementing selected behavior from an accepted spec | Story packet |
| Change request | Changing, fixing, or refining accepted behavior | Story packet or direct patch |
| New initiative | Adding a larger product area that needs multiple stories | Initiative notes plus story packets |
| Maintenance request | Changing technical, operational, or dependency behavior | Story packet, validation report, or decision |
| Harness improvement | Improving how humans and agents collaborate | Direct docs update or `docs/HARNESS_BACKLOG.md` |

Do not create or extend a monolithic spec by default after intake. Use product
docs, stories, decisions, and initiative notes as the living surface.

## Lanes

### Tiny

Use for low-risk docs, copy, names, or narrow edits.

Requirements:

- Patch directly.
- Keep affected docs current.
- Run available quick checks.
- Update the harness only if friction was found.

### Normal

Use for story-sized behavior with bounded blast radius.

Requirements:

- Create or update one story file from `docs/templates/story.md`.
- Link relevant product docs.
- Add or update validation expectations.
- Implement the smallest vertical slice when implementation exists.
- Update `docs/TEST_MATRIX.md`.

### High-Risk

Use when the work can affect security, data, scope, contracts, or multiple
roles/platforms.

Requirements:

- Create a story folder using `docs/templates/high-risk-story/`.
- Fill in `execplan.md`, `overview.md`, `design.md`, and `validation.md`.
- Ask for human confirmation before implementation if direction is ambiguous.
- Record a decision when behavior or architecture changes meaningfully.

### Auto

A normal-lane story that the agent may land without a human approval. Off
unless the repository opts in: the file `.harness/auto-lane` holds the one word
`on`. Only a human writes that file; an agent never creates or changes it.

Use when all of these hold at intake:

- 0 risk flags and no hard gate.
- The story is a normal-lane packet that already exists; high-risk work is never
  auto.
- The work touches no L3 category (`docs/HARNESS.md` → `**Enforcement.**`) and
  none of the files that hold the lane's own checks: `.harness/`, `CLAUDE.md`,
  `.claude/skills/`, any script a rung or gate runs (`scripts/validate.sh`,
  `scripts/harness-check.sh`, the source of the deviation scan, and the like),
  `docs/HARNESS.md`, `docs/FEATURE_INTAKE.md`, or CI config.
- `.harness/deviation-scan` (L1) is enabled.

This list is the one place that says when a story may be auto; other docs
point here.

Requirements: everything the normal lane asks, then the end-of-story checks in
`docs/HARNESS.md` → `### State Machine`, **Auto lane**. At `todo →
in_progress` intake writes `Lane: auto` in the workpad Notes; the packet's
`## Lane` stays `normal`. If a check fails, the story drops to the normal lane
and stops at `human_review` for the human.

## Risk Checklist

Mark one flag for each item that applies:

| Risk flag | Applies when the work touches |
| --- | --- |
| Auth | login, logout, sessions, JWT, password, refresh token |
| Authorization | roles, permissions, tenant or company scope |
| Data model | schema, migrations, uniqueness, deletion, retention |
| Audit/security | audit logs, privacy, sensitive data, access logs |
| External systems | email, payments, cloud services, provider SDKs, queues, webhooks |
| Public contracts | API shape, response envelope, client-visible behavior |
| Cross-platform | desktop/mobile/browser split, native shell behavior, deep links |
| Existing behavior | already implemented or test-covered behavior changes |
| Weak proof | unclear or missing tests around the affected area |
| Multi-domain | more than one product domain changes at once |

## Classification

```text
0 flags, opted-in repository, the Auto conditions above:
  auto

0-1 flags:
  tiny or normal, based on code impact

2-3 flags:
  normal with stronger validation

4+ flags:
  high-risk

Any hard gate:
  high-risk unless the human explicitly narrows scope
```

Hard gates:

- Auth.
- Authorization.
- Data loss or migration.
- Audit/security.
- External provider behavior.
- Removing or weakening validation requirements.

What narrows the scope: an instruction that names the exact value to change,
such as "switch the default model to `<model-id>`". Go on in the normal lane
without asking again, and reopen the story that owns the value, so its evidence
and matrix row are renewed. This covers that value only. Stop and ask when the
value is left open ("use a newer model"), or when the work needs another change
behind a hard gate.

## Output

At the end of intake, the agent should be able to say:

```text
Lane: normal
Reason: touches authorization, API contract, and audit behavior.
Docs: permissions, account-settings, audit-log.
Story: docs/stories/epics/E02-access-control/US-007-manager-updates-role.md.
Validation: unit, integration, E2E.
```

In PR mode (`.harness/git-mode` holds `pr`, `docs/HARNESS.md` → `### State
Machine`, **Git mode**) a new story's ID is its key in the team's tracker
(`PROJ-123`) or one the human gives, never the next local number, and the packet
is committed on the story branch, not on the main branch.
