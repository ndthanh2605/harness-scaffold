---
name: harness-supervise
description: >
  Independently re-verify a story at the in_progress → human_review gate:
  confirm Declared Files match what was actually touched, every workpad
  Deviation is ratified (not open), every Validation command actually passes
  when rerun, any Evidence field genuinely substantiates its claim with
  the right kind of proof for the change, and the diff does what each
  acceptance criterion asks.
  Mechanizes the harness's L2 enforcement tier (evidence + independent
  rerun), and feeds each defect it finds into docs/GARDEN_LEDGER.md.
  Produces a verification report, never an approval — must escalate,
  never resolve, anything touching an L3 category. Invoke before a story
  moves to human_review, or when closing a HARNESS_BACKLOG.md item.
---

# Harness Supervise

## Goal

Give the human a pre-triaged review instead of a cold read: independently
confirm everything that is mechanically checkable about a finished story or
backlog claim, and name — without resolving — anything that genuinely needs
human judgment.

This skill exists so L2 enforcement (`docs/HARNESS.md` → `**Enforcement.**`)
is a real, invocable procedure, not informal "trust the implementing agent"
guidance. Run it with **no shared context** from the work being checked — a
fresh invocation, not a continuation of the session that did the work.

## Hard Boundary

This skill may confirm or flag **L0–L2 items only**. It must never resolve or
silently clear anything that touches an **L3** category:

- The five `CLAUDE.md` Harness Change Policy categories: architecture
  direction, removing or weakening a validation requirement, changing the
  source-of-truth hierarchy, changing risk classification rules, replacing
  the feature workflow.
- A deviation that changes a public interface/signature, swaps a dependency,
  or bends an architecture constraint.

If any step below surfaces one of these, stop checking that item and list it
under "Needs your decision" in the report. Do not mark it verified. A cheap
mechanism quietly substituting for the expensive one on exactly the decisions
the taxonomy protects would defeat the taxonomy itself.

## Inputs

- A story packet path (`docs/stories/<ID>-<slug>.md`, or the high-risk
  `execplan.md`) at `in_progress` or claiming readiness for `human_review`
  (in PR mode the close-out commit already reads `done`).
- Its workpad sibling.
- Optionally, a `docs/HARNESS_BACKLOG.md` item claiming `implemented`.

## Steps

1. **Declared Files check.** Read the story's `## Declared Files`. Run
   `git diff --name-only <merge-base>..HEAD` (or the relevant commit range)
   and compare. Every touched file must be declared. A declared file that
   was never touched is not a problem; an undeclared touched file is — name
   it exactly.

2. **Deviations check.** Read the workpad's `## Deviations`. Every entry must
   read `(status: ratified)`. Any entry still `(status: open)` is an
   unratified invariant crossing — this is an L0 violation `harness-check.sh`
   should also catch on a `done` story, but confirm it here too and name the
   entry.

3. **Independent rerun.** For every row in the story's `## Validation` table
   and every command listed in its `## Evidence` section, **rerun it
   yourself** and read the actual output. Do not accept the workpad's or
   story's claimed result as given — that claim is exactly what this skill
   exists to check. Compare against the stated expectation. A command that
   cannot be rerun (e.g. it required a now-deleted temporary fixture) is not
   a pass — note it as unverifiable and list it under "Needs your decision."

4. **Evidence substantiation.** For any `Evidence` field (story or backlog
   item), check that the cited observation actually shows what it claims —
   read the referenced diff, output, or fixture result yourself. "Evidence"
   that only restates the claim in different words does not substantiate it;
   flag it.

   Then check that it is the right kind of proof, using `docs/EVIDENCE.md`:
   - Name each kind from the diff and from the form in which people receive
     the change, not from what the packet calls it.
   - Compare the evidence with the row for that kind and with the rules for
     every kind. Trace each check to its inputs: what does it compare with, and
     who or what made that? Read the reports it cites, not only the summary.
   - Proof that is missing is a mismatch even when every rerun passed, and even
     when the packet says openly that it was left out. It counts as missing only
     when something the story claims or could break rests on it. Report it as
     `<kind>: missing <proof>`, and say if the packet disclosed it.
   - Evidence that shows the claim is false, or a summary that leaves out what its
     own report found, is worse than missing proof. Report it first, as
     `<kind>: contradicted by <file>`.
   - A driver, setup script or feature map can need a cold start:
     `docs/EVIDENCE.md` says when and how. If no valid one is recorded, start the
     fresh agent yourself; your own run does not count, because you have
     read the story. Do not run it when you cannot start an agent, or when it
     would touch a real device (an emulator is not one), shared data, a paid
     service or settings outside the checkout. Then report `cold start not run: <document>`, the
     reason, and the prompt to use.

5. **Acceptance criteria.** Read the story's `## Product Contract` and each
   acceptance criterion against the diff of the Step 1 range itself; a ticked
   box in the workpad is not proof. Sort every finding into one of three lists:
   - **Missing or partial:** a criterion, or part of one, that no change does.
   - **Wrong:** a change that does something other than a criterion or the
     Product Contract says, or breaks one.
   - **Not asked for:** a behavior change no criterion or Product Contract
     sentence asks for. The story's own packet, workpad, tests and matrix row
     are not on it.

   Quote the criterion for each finding (for "not asked for", the nearest one,
   or `none`) and name the file and line. A part only a command can show is
   judged by its Step 3 rerun, not listed as missing. A finding that also
   touches the Hard Boundary goes to Step 6 as well.

6. **L3 scan.** Before concluding, check whether anything touched in this
   change falls under the Hard Boundary above. If so, stop treating it as a
   normal finding — list it explicitly under "Needs your decision," not under
   any verified section, regardless of how confident the rerun was.

7. **Ledger feed.** For each finding from Steps 1–5 that names a defect
   (an undeclared file, an open deviation, a failed rerun, unsubstantiated
   evidence, proof missing for a kind, a failed cold start, a criterion
   missing, partial or wrong), ask: could an L0
   check (`scripts/harness-check.sh`, a `.harness/quick` gate) or an L1 hook
   have caught it before review? Then
   append or update a `docs/GARDEN_LEDGER.md` row. Reuse an existing `id`
   when the class matches: add the location, bump `count` per the ledger's
   counting rule, set `last seen`. Otherwise add a row at `tallied`. Start
   `impact` with `L2 (supervise <story id>):` and end it with
   `L0-catchable: yes — <which check>` or `L0-catchable: no — <why>`. Never
   change a row's `status`: promotion stays with `harness-gardener` and its
   Rule of Three. Pure L3 items from Step 6 get no row, nor does
   a cold start you could not run or a change not asked for. No defect, no write.

8. **Report.** Produce a short report with exactly two sections:
   - **Verified (L0–L2):** each check from Steps 1–5 that passed, one line
     each, with the command/output that proves it — not just "looks fine."
     For Step 5, name the criteria met.
   - **Needs your decision:** anything from Step 2 (open deviation), Step 3
     (failed or unverifiable rerun), Step 4 (unsubstantiated evidence, proof
     missing for a kind or contradicting the claim, a cold start that failed or
     was not run), Step 5 (the three lists, each under its own label and
     reading `none` when empty), or
     Step 6 (L3 touch) — one line each, naming the item and why it needs a
     human, not a restatement of the whole diff. Put what makes the story's main
     claim doubtful first. End each defect line with
     the ledger `id` Step 7 wrote; an item Step 7 gives no row (a change not
     asked for, a pure L3 item, a cold start not run) carries no `id`.

   If "Needs your decision" is empty, say so explicitly — do not omit the
   section.

## Without Subagents

When you cannot start a fresh agent, run every step yourself, in a new session
that has not seen the work if you can, and start the report with
`Not independent: rerun by <the session that did the work | a new session>`. An
agent that has read the work can share its blind spots, so the human must read
the report as the implementer's own check, not an L2 rerun.

## Output

A two-section verification report (above), left for the human to read at the
`in_progress → human_review` gate (or alongside a `HARNESS_BACKLOG.md`
closure claim). This skill never changes a story's `## Status` field and
never marks a backlog item `implemented` — that remains the human's call,
informed by this report. Its only file write is the Step 7 ledger rows.

In the auto lane (`docs/HARNESS.md` → `### State Machine`, **Auto lane**) the
implementing agent reads a clean report as one of its checks: every item under
"Needs your decision" reads `none`, and the report does not start `Not
independent`. Write
the report the same way for every lane; never soften an item so that a story
stays in the auto lane.

## Related Skills

- `harness-git-commit`, `harness-git-push`: run before this skill, to produce
  the commit range this skill reruns validation against.
- `harness-intake`: the router this skill is cited from at the
  `in_progress → human_review` step.
