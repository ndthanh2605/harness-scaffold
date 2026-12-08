# Garden Ledger

Weed tallies persisted across `harness-gardener` runs. The Rule of Three
counts recurrences from this file, so keep `id`s stable and never delete a
row. A pulled weed stays at `tallied`, and a retired rule moves to `retired`.

Last sweep: none

| id | kind | count | first seen | last seen | impact | status | enforced at |
| --- | --- | --- | --- | --- | --- | --- | --- |

`count`: distinct locations (files, plus later sweeps that find it again); repeats inside one file in one sweep count once
`kind`: workaround | justification-comment | nondeterministic | unverifiable | token-cost
`status`: tallied | proposed (promotion filed, not yet shipped) | promoted-structure | promoted-L0 | promoted-L1 | promoted-test | promoted-invariant | promoted-skill | promoted-prose | retired
