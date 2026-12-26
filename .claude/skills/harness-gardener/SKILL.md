---
name: harness-gardener
description: >
  Periodic weed sweep. Finds patterns agents would copy (workarounds,
  justification comments, non-deterministic or unverifiable code, token-heavy
  prose rules), tallies them in docs/GARDEN_LEDGER.md, and promotes only
  recurring or harmful weeds (Rule of Three) to a durable rule at the cheapest
  layer that can catch them: structure, then an L0/L1 check, then a test,
  then an invariant or model, then a skill, prose last. Also prunes prose rules a check already enforces. Read-only and
  report-only. Invoke on a schedule, on a new diff/PR, or when asked to
  "garden", "weed", or "sweep" the repo. Its `audit` mode is a one-shot
  baseline (rung timings, a start from the docs alone, where past bugs came
  from and whether a check would notice them again, one verdict per layer):
  run it once after installing the harness into a repo.
---

# Harness Gardener

## Goal

The repository is the largest context an agent reads. A workaround that
survives review looks like house style to the next agent, which copies it.
This routine removes weeds before they spread and makes each recurring one
impossible to reintroduce, without growing the prose rulebook.

## Hard Boundary

- **Read-only.** The gardener writes exactly two things: its report and
  `docs/GARDEN_LEDGER.md`. Every fix it proposes ships through the normal
  intake lanes (`harness-intake`): a weed pull is usually tiny, a new check
  is a normal story.
- **Escalate L3, never resolve it.** A promotion that bends an architecture
  constraint, swaps a dependency, changes a public interface, or touches any
  `CLAUDE.md` Harness Change Policy category is listed under
  `Needs human decision` and stops there (see `principle-enforcement-tiers`).
- **Removing a check or validation requirement is L3.** Pruning applies to
  prose only.

## Step 1 — Scope

| Mode | Use when | Range |
|------|----------|-------|
| `diff <ref>` | A PR or new commits landed | `git diff <ref>...HEAD` |
| `sweep` | Scheduled run | Whole tree; compare against the ledger's `Last sweep` SHA |
| `audit` | Once after install, or on request | Whole repo and its full history |

Record the mode, range, and HEAD short SHA at the top of the report.
An auto-lane story (`docs/HARNESS.md` → `### State Machine`, **Auto lane**)
runs `diff <main branch>` over its own range before `merging`, in a fresh
subagent as `harness-supervise` does, never in the implementing agent's
context. That subagent marks each finding `nit` or not; one that is not a nit
stops the story at `human_review`. The report goes in the story's workpad, any
ledger rows go in the story's last commit (workpad and ledger only), and
`Last sweep` does not move.
For `audit`, follow `references/audit.md` instead of Steps 2–7; it reuses
Steps 3–5 for classification, counting, and placement.

## Step 2 — Detect (deterministic first)

Run cheap, repeatable scans before any judgment pass, so two runs on the same
tree find the same weeds.

1. If `.harness/deviation-scan` exists, run it and take its findings.
2. Otherwise grep the scope with its `MARKER_RE` (from
   `.harness/deviation-scan.example`): `TODO`, `FIXME`, `HACK`, `XXX`,
   `@ts-ignore`, `eslint-disable`, `noqa`, `type: ignore`,
   `except: pass`, `#[allow(`.
3. Grep for timing patches: `setTimeout(`, `requestAnimationFrame(`,
   `sleep(`, `time.sleep`, `Thread.sleep`, retry loops in tests.
4. Run `bash scripts/harness-check.sh` and collect every `warn:` line (rule
   budget) as a token-cost weed.
5. List every opted-out rung: a `.harness/<rung>` hook (not `*.example`) whose
   body only prints `skip` or `skip: <reason>`. Find them with
   `grep -lE '^[[:space:]]*(echo|printf)[[:space:]]+.?skip(:|[^a-z_]|$)' .harness/*`
   and read each hit's body. Record the rung and its reason (or "no reason" for a
   bare `skip`) under `### Skipped rungs` in the report. Do not judge whether the
   reason still holds; the human decides.
6. Only then read the hits and their neighbours to classify them.

## Step 3 — Classify

| Kind | Looks like | Why it spreads |
|------|------------|----------------|
| `workaround` | suppressed warning, marker, swallowed error | copied as "how we do it here" |
| `justification-comment` | prose defending a shortcut ("we use setTimeout because...") | the next agent finds the excuse convincing |
| `nondeterministic` | sleeps, timing patches, order- or clock-dependent tests | produces flaky proof |
| `unverifiable` | code with no test, command, or artifact that proves it works, or with a repeatable check that could run in a rung but is wired into none (recorded proof from a device or a person is fine) | cannot be checked by a reviewer or agent |
| `token-cost` | duplicated prose rules, over-budget skill/CLAUDE.md, prose a check already enforces | every agent run pays for it |

Give each weed a stable kebab-case `id` (for example
`settimeout-ui-patch`). Reuse an existing ledger `id` when the pattern
matches. Recurrence counting depends on stable ids.

## Step 4 — Rule of Three

`count` measures recurrence, not volume. It is the number of distinct
locations: each different file where the weed appears, plus each later sweep
that finds it again. Several hits in one file during one sweep count as 1.
For each weed, add the new locations to its ledger row, set `last seen` to
today, then decide:

- **Promote** when `count >= 3`, **or** the weed
  has caused a real bug, flaky run, or revert (cite it under `impact`).
- **Otherwise pull it.** Propose the removal as a tiny-lane fix and leave
  the row at `tallied`. Do not write a rule for a one-off.

## Step 5 — Place the rule as low as it can go

Try each layer in order. Stop at the first one that can catch the weed:

1. **Structure.** Make the weed impossible to write: delete the API, wrap
   it behind one sanctioned helper, use a type that rejects the bad state,
   or set a folder/import boundary.
2. **L0/L1 check.** Use a `harness-check.sh` rule, a `.harness/quick` lint,
   or a `deviation-scan` pattern. The failure message must state the fix,
   not only the violation. A check costs zero tokens at agent run time.
3. **Test or fixture.** A committed reproduction of the weed's failure that
   runs in a validation rung. Use it when no pattern can express the weed
   but a reproduction can (example: a CRLF fixture instead of a comment
   defending a CRLF strip).
4. **Invariant or model.** A runtime assertion, property test, or model
   check (TLA+, Lean, Z3). Use it only when the weed sits in a state machine,
   protocol, or invariant that example tests cannot cover.
5. **Skill or playbook.** Use this only when detection needs judgment a
   pattern cannot express.
6. **Prose rule** in `CLAUDE.md` or a doc. Use this last, and only with a
   one-line reason why layers 1–5 cannot catch the weed. Include one
   concrete example of the failure.

Write the chosen layer and its location into the ledger row (`promoted-L1`,
`.harness/deviation-scan`, and so on).

## Step 6 — Prune the rulebook

Every prose rule costs tokens on every run. On each sweep:

- List prose rules in `CLAUDE.md` and the shipped skills that an existing
  check already enforces. Propose deleting the prose and keeping the check.
- List prose rules that a new check could enforce. Propose demoting them
  (prose to check) as a normal story.
- When nobody knows whether a costly prose rule still changes what agents do,
  propose testing it with `references/ablation.md`.
- Report every `warn: ... over budget` line with a concrete split or cut.

## Step 7 — Report

```
## Garden Report — <date> — <mode> <range> @ <sha>

### Pulled (tally only)
| id | kind | where | proposed fix |

### Promoted (Rule of Three met)
| id | kind | count / impact | layer | proposed change (surface + diff summary) |

### Prune
| prose rule (file:line) | enforced by / could be enforced by | action |

### Needs human decision (L3)
- <item> — <which L3 category>

### Skipped rungs (does each reason still hold?)
| rung | reason (or "no reason") |

### Ledger
<rows added/updated>
L2 debt: <N> supervise rows `L0-catchable: yes` and not promoted
```

Each promoted item becomes a story proposal or a `HARNESS_BACKLOG.md` entry.
The backlog entry must carry an `Evidence` field that cites the ledger row
and its occurrences. Update `Last sweep` in the ledger to HEAD.

Rows whose `impact` starts `L2 (supervise ...)` were written by
`harness-supervise`. Count those marked `L0-catchable: yes` whose `status`
is not `promoted-*` and report the count as L2 debt. Each one is a defect
that review caught by judgment when a check could have caught it. The count
should fall over time. If it rises across sweeps, propose the cheapest
check first.

## Scheduling

The gardener is a routine. The harness ships no scheduler; pick one that
fits the project:

- In-session: `/loop 1d /harness-gardener sweep`
- Cloud: `/schedule` a daily or weekly `harness-gardener sweep`
- Headless: `claude -p "/harness-gardener sweep"` from cron, or
  `/harness-gardener diff origin/main` from a PR hook

Adding a CI workflow or cron file is new infrastructure. It needs its own
story (see the v0 scope rule in `CLAUDE.md`).

## Related Skills

- `harness-intake`: every proposed fix enters through it.
- `harness-supervise`: re-verifies a promoted check's story before review.
- `principle-enforcement-tiers`: the L0–L3 levels this routine places rules
  into.
