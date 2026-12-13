# pstack Routing Map (Optional)

This file maps specific harness-workflow moments to specific skills from the
`pstack` Claude Code plugin, for agents who happen to have it installed. The
mapping is deliberately scoped narrow — seven touchpoints, not every `pstack`
skill (see `docs/HARNESS.md` → `**Enforcement.**` for why this harness keeps
its own L2 mechanism rather than an overlay's).

**This is a soft, optional cross-reference, never a dependency.** Every row
below names a fallback for when `pstack` is not installed, and every
touchpoint still works correctly without it. Nothing in this harness ever
fails, blocks, or degrades because `pstack` is absent.

**Explicitly rejected:** `pstack`'s own `principle-never-block-on-the-human`
autonomy posture is **not** adopted anywhere in this harness. The Harness
Change Policy's L3 hard gates and the Plan Deviation Protocol's ratification
requirement remain authoritative everywhere; nothing here loosens them. The
autonomy default is rejected because it would bypass those gates, not because
of where it comes from.

| Harness-workflow moment | Optional pstack skill | When to use it | Fallback if `pstack` is absent |
| --- | --- | --- | --- |
| Designing a high-risk `execplan.md` | `pstack:architect` | Before writing the design, when the shape of the implementation is genuinely open | Write the execplan directly from `docs/templates/high-risk-story/execplan.md` |
| Mining a finished story's transcript for Growth Rule lessons | `pstack:reflect` | At story close, looking for a `HARNESS_BACKLOG.md`-worthy pattern | Write the backlog entry by hand, with its mandatory `Evidence` field (see Growth Rule in docs/HARNESS.md) |
| Critiquing work before the `in_progress → human_review` gate | `pstack:interrogate` | As an extra adversarial pass alongside, never instead of, `harness-supervise` | `harness-supervise` alone (it is the harness's own, non-optional L2 mechanism — see `principle-enforcement-tiers`) |
| Parallel research or multi-option exploration | `pstack:swarm` / `pstack:arena` | Comparing several independent approaches before committing to one | Dispatch ordinary fresh subagents/forks, one per option |
| Reviewing comment weeds found by a `harness-gardener` sweep | `pstack:no-comments` | When a sweep finds `justification-comment` weeds; a reviewer who did not write the comments judges them | Classify by hand with `harness-gardener` Step 3 |
| Generating a project's `.harness/<rung>` validation hooks | `pstack:create-verification-skill` | Onboarding a new consumer project's stack-specific validation | Copy `.harness/*.example` to the real name by hand and fill in commands |
| Writing a story's `Model/Property` proof | `pstack:create-formal-verification-skill` | The story owns a state machine, protocol, or invariant library that example tests cannot cover | Write a property test with holdouts and mutants in the project's own test runner, or a TLA+/Lean model by hand |
