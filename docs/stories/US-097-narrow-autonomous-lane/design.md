# Design

## Domain Model

Lane `auto`: a normal-lane story with an extra end path. Switch:
`.harness/auto-lane`, one word `on`; absent or anything else = off.

## Application Flow

1. Intake: opted in, 0 flags, no hard gate, existing normal-lane packet, no
   change under `.harness/` or in `CLAUDE.md`, no L3 touch, deviation scan
   enabled → `Lane: auto` (workpad records it).
2. Work as in the normal lane.
3. `in_progress → human_review`: as today (supervise runs here).
4. Auto checks, each recorded with its proof in the workpad Notes: intake
   conditions over the whole range; `.harness/deviation-scan` passes and no
   deviation is recorded; `validate.sh quick` green on the last commit; the
   supervise report is clean ("Needs your decision" `none`, not `Not
   independent`); `harness-gardener diff <main branch>` over the range, every
   finding a nit.
5. All pass: the agent moves to `merging`. ff: `harness-git-push` lands it. PR:
   the close-out commit carries the records, the PR body carries the supervise
   and gardener reports, the host merges under its own rules.
6. Any fail: `Auto lane: dropped — <check>` in the workpad; the story stops at
   `human_review`, normal lane from then on.

## Interface Contract

No script interface changes. Intake report gains the value `auto` for **Lane**.

## Data Model

One optional, human-written file, `.harness/auto-lane`. Not shipped by the
installer; no script reads it.

## UI / Platform Impact

None.

## Observability

Workpad Notes hold each check's proof, or the drop line; in PR mode the PR body
holds both reports.

## Alternatives Considered

1. A statement in the consumer's `CLAUDE.md` as the opt-in. Rejected: prose an
   agent can misread or reword, and the managed block is rewritten by the
   installer; a one-word file mirrors `.harness/git-mode` and an agent cannot
   miss it.
2. A script check for the switch (like git-mode's fail-closed parser).
   Rejected: absent and unknown both mean off, which is already the safe side;
   there is nothing to refuse.
3. Turn on host auto-merge (`gh pr merge --auto`) in PR mode. Rejected: PR mode
   forbids the agent to merge, approve or enable auto-merge; whether a PR merges
   without a review is the host's branch-protection setting.
4. Let the agent fix gardener nits before merging. Rejected: a fix changes the
   range after the supervise pass; nits are recorded instead.
5. Keep a later backfill review as the safety net. Replaced by the per-range
   gardener diff sweep, which runs before landing instead of after.
