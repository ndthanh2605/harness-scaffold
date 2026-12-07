# Garden Ledger

Weed tallies persisted across `harness-gardener` runs. The Rule of Three
counts recurrences from this file, so keep `id`s stable and never delete a
row. A pulled weed stays at `tallied`, and a retired rule moves to `retired`.

Last sweep: none

| id | kind | count | first seen | last seen | impact | status | enforced at |
| --- | --- | --- | --- | --- | --- | --- | --- |

`kind`: workaround | justification-comment | nondeterministic | unverifiable | token-cost
`status`: tallied | proposed (promotion filed, not yet shipped) | promoted-structure | promoted-L0 | promoted-L1 | promoted-skill | promoted-prose | retired
