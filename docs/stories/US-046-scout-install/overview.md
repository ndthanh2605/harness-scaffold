# Overview

## Current Behavior

`scripts/scout-enrich.py` works and is proven in this repository, but the
installer does not copy it and no `.claude/settings.json` registers it. A
consumer repository cannot get it.

## Target Behavior

`install-harness.sh --with-scout` installs the hook: it copies the hook files,
adds one entry to the target's `.claude/settings.json`, and ends by saying
whether enrichment is active or what is still missing. Without the option an
install is the same as today. `--update` refreshes the hook files in a
repository that already has them.

## Affected Users

- People who install the harness and want enclosing definitions in search results.
- Everyone who works in such a repository: `.claude/settings.json` is shared
  through git, so the hook also runs on machines without Python or the pack.

## Affected Product Docs

- `docs/ADOPTION.md` (only the option in "Upgrading an Existing Install"; the full
  section comes with the `harness-scout` story)
- `scripts/README.md`

## Non-Goals

- The `harness-scout` skill and the "Optional: Scout Enrichment" section of
  `docs/ADOPTION.md`: next story.
- Downloading Python, the language pack or its grammars.
- An uninstall option. The steps to remove the hook are printed in the docs.
- Extending the manifest drift check to all of `scripts/` (stays in the backlog).
- Running the enrichment cases in CI (own backlog item).
