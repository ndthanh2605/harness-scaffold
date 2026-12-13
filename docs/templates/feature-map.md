# Feature Map Template

A feature map records how to reach and drive each user-facing feature, so that
an agent can verify one without rediscovering it. It is optional and suits
repos that have a UI.

- Put it in `docs/product/features/`: a `README.md` index and one file per
  feature. Keep it tracked in git; a map under an ignored path has no history
  and does not reach other machines.
- A partial map is fine. Add a feature when a story touches it, and say in the
  index what is not covered yet.
- Record user paths, stable handles, required state, commands and observable
  proof. Implementation detail belongs elsewhere.

## Index: `docs/product/features/README.md`

```markdown
# <App> feature map

Scope: <what is covered, and what is not yet>

## Start here

<preconditions and how to start the driver>

## Features

| Feature | File | Drive command |
| --- | --- | --- |
| <user-facing name> | `<feature>.md` | `<command>` |

## Proof

<!-- Optional. -->

- What counts as proof: <observable result>
- Where the driver writes artifacts: <path>
- A path that cannot be reached: report it as skipped, with the reason.
```

## Feature file: `docs/product/features/<feature>.md`

Keep these headings in this order.

```markdown
# <Feature name>

<one paragraph of user-visible behavior>

## Sub-features

- <behavior>

## How to get to it (user POV)

<steps a user takes>

## Driving it with <tool>

<commands, and what each one proves>

## Gotchas

- <timing, state or selector trap>

## End state

<!-- Optional: the checks that must hold when the feature works. -->

- <check>
```
