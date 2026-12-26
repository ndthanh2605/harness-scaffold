---
name: harness-intake
description: >
  Run the harness feature intake workflow before starting any task in this project.
  Classifies the input, selects the execution lane, locates or proposes the story
  packet, and confirms the agent is cleared to proceed. Invoke at the start of
  every non-trivial task — before reading code, before planning, before any
  implementation. Triggers on any user request that involves creating, changing,
  or fixing something in the project.
---

# Harness Intake

This skill is **rigid**. Follow every step in order. Do not skip steps because
the task seems obvious. The intake process is the harness's primary defence
against scope drift and misclassified risk.

---

## Step 1 — Read the source files

Before classifying, read these two files fresh:

```
docs/FEATURE_INTAKE.md   ← classification rules and lane definitions
docs/stories/            ← list what stories already exist
```

Do not rely on memory of prior reads. Harness docs are living documents. Also
search `docs/HARNESS_BACKLOG.md` and the code the request names: an open item or
existing code may already cover it.

---

## Step 2 — Identify the input type

Match the user's request to exactly one of:

| Type | Signal |
|------|--------|
| **New spec** | User provides a full product spec or requirements document |
| **Spec slice** | User provides a focused subset of an existing spec |
| **Change request** | Modify or extend something already in the harness |
| **New initiative** | Adds a capability with no prior story or spec |
| **Maintenance request** | Fix, clarify, or update without adding capability |
| **Harness improvement** | Change to the operating model, skills, or docs infrastructure |

If the request spans more than one type, treat it as the **highest-risk** type present.

---

## Step 3 — Run the risk checklist

Read the Risk Checklist in `docs/FEATURE_INTAKE.md` and count how many flags apply
to this request. Then apply:

| Flags | Lane |
|-------|------|
| 0–1 | **tiny** or **normal** based on code impact |
| 2–3 | **normal** with stronger validation |
| 4+  | **high-risk** |

**Hard gates — always high-risk regardless of flag count:**
- Auth or authorization changes
- Data loss or migration
- Audit or security
- External provider behavior
- Removing or weakening any validation requirement

If a hard gate applies and the human has not explicitly narrowed scope,
stop and ask before proceeding. An instruction that names the exact value to
change does narrow it, to the normal lane: see "What narrows the scope" in
`docs/FEATURE_INTAKE.md`.

**Auto** applies only when `.harness/auto-lane` holds `on`, the count is 0, no
hard gate applies, the story is an existing normal-lane packet, and the
conditions under "Auto" in `docs/FEATURE_INTAKE.md` → Lanes hold. Otherwise
choose as above; never pick auto because the work looks easy.

---

## Step 4 — Locate or propose the story

Search `docs/stories/` for an existing story that covers this request.

- **Found:** note the file path and current `## Status`. Confirm the status gate
  allows the next action (see state machine in `docs/HARNESS.md`).
- **Not found (tiny/normal):** propose creating a new `story.md` packet.
  Do not create it until the human confirms.
- **Not found (high-risk):** propose creating the full high-risk bundle
  (`story.md`, `execplan.md`, `workpad.md`). Do not create until confirmed.
- **Already done:** if the code or a `done` story already does what is asked,
  create nothing: show the facts and ask what, if anything, should change.

In PR mode (`.harness/git-mode` holds `pr`), a new packet's ID is the story's
key in the team's tracker (`PROJ-123`), or the one the human gives; never
propose the next local number. When the request names no key, the ID is an
open decision for the round below.

Before you propose a new packet or fill in a draft one, settle its open decisions:

1. List the decisions the packet needs that the request and the docs leave open:
   scope, behavior, proof, the files it may touch.
2. Look up facts (what a file says, what the code does, what past stories did)
   yourself. Do not ask the human for them.
3. Ask the human the open decisions whose prerequisites are settled, all in one
   numbered round, each with your recommended answer and a one-line reason.
4. Apply the answers and repeat for the decisions they unblock until none is open.

Skip the round when nothing is open. The questions add no lane, gate or risk
rule; if an answer changes the scope, run Step 3 again on the new scope.

---

## Step 5 — Check scope against the no-speculative-scaffolding rule

Confirm the request does not violate this rule:

> Do not add new application source folders, platform shells, package
> scripts, CI, test runner config, or infrastructure speculatively. Add them
> only when the current story explicitly calls for them — regardless of how
> much application code already exists elsewhere in the repository.

This is about not adding *unrequested* structure, not about assuming the
repository is empty. A repository with substantial existing implementation
still follows this rule for anything new.

If the request would violate this, surface it explicitly before proceeding.

---

## Step 6 — Produce the intake report

Before doing any implementation work, output a short report in this exact format.
In one message, put the facts and the proposal first, then the numbered question
round, and this report last. On the already-done path the facts stand in for the
proposal and the "what should change?" question is the one open decision: write
**Lane:** `n/a — already done`, **Story:** the `done` story that owns it,
**Open decisions:** `1 waiting for answers` and **Cleared to proceed:** `no`;
the other fields read **Risk flags:** `0 — none`, **Hard gate:** `no`,
**v0 constraint:** `clear` and **Relevant principles:** `none (no implementation)`.
Step 3 (risk flags and hard gates) is not run on this path.

```
## Intake Report

**Input type:** <type>
**Lane:** <tiny | normal | auto | high-risk | n/a — already done>
**Risk flags:** <N> — <list flags, or "none">
**Hard gate:** <yes — <which one> | no>
**Story:** <path/to/story.md — status: <status>> | proposed: <title>
**Open decisions:** <none | N settled with the human | N waiting for answers>
**v0 constraint:** <clear | violation: <description>>
**Relevant principles:** <principle-* skills that apply to this lane — see below>

**Cleared to proceed:** <yes | no — reason>
```

Lane-to-principle mapping (cite by name, do not inline their content):

| Lane | Relevant principles |
|------|----------------------|
| tiny | `principle-default-posture` (no story/workpad, so this is the only one with a surface) |
| normal | `principle-default-posture`, `principle-invariant-markers`, `principle-plan-deviation` |
| auto | same as normal, plus `principle-enforcement-tiers` (its checks replace the human approval) |
| high-risk | all of the above, plus `principle-enforcement-tiers` (hard gates and L3 categories are most load-bearing here) |

Do not begin implementation until the report is written and, for high-risk
requests, the human has acknowledged it.

---

## Step 7 — Transition story status

If proceeding:

- If story is `todo`: transition to `in_progress` only after creating the
  story's worktree (`harness-git-worktree`), running `harness-git-pull` in it
  and filling in the workpad sibling. Record the transition in the workpad.
  In PR mode the worktree comes first and the packet is written and committed
  in it (`harness-git-worktree` → PR Mode).
- If story is already `in_progress`: confirm you are the intended continuation
  (check workpad Notes for prior agent context).
- If story is `blocked`: do not proceed without human resolution of the blocker.

For agents with the optional `pstack` plugin installed, `references/
pstack-routing.md` maps a small, named set of harness-workflow moments to
specific `pstack` skills — soft and optional throughout; every harness
behavior works correctly without it.

At the `in_progress → human_review` transition, invoke `harness-supervise`
(a fresh, no-shared-context invocation) before presenting the work to the
human (no PR is required — the agent presents commits/diff/summary in chat;
see `docs/HARNESS.md` → `### State Machine`) — it mechanizes the L2
enforcement tier (see
`principle-enforcement-tiers`) by independently re-verifying Declared Files,
Deviations, Validation, and Evidence, and reports what still needs a human
decision rather than approving on your behalf. In PR mode the review is the
pull request: `harness-git-push` (PR Mode) puts the supervise report in its
body. In the auto lane the agent moves on to `merging` itself only after the
checks under **Auto lane** in `docs/HARNESS.md` → `### State Machine`; any
failed check stops the story at `human_review` as usual.

---

## Done definition reminder

When you finish the task, confirm each item before declaring done:

- [ ] Requested change completed or blocker documented
- [ ] Affected product docs, stories, and TEST_MATRIX.md rows updated
- [ ] Validation commands run (if they exist)
- [ ] Out-of-scope discoveries added to `docs/HARNESS_BACKLOG.md`
- [ ] Final response states what changed and what was not attempted
