# Overview

## Current Behavior

`scripts/secret-scan.sh` (US-013) matches each staged or pushed path against
its secret-file pattern case-sensitively. `.ENV`, `X.PEM`, `ID_RSA`,
`Secrets/token` and every other case variant of a secret name pass both the
commit gate and the push gate. Reproduced 2026-12-08: staged `.ENV` and
`X.PEM` → `ok: secret-scan: 2 path(s) checked, no secret-file match.`, exit 0.
On case-insensitive file systems (Windows, macOS default) such names are
common, so the gate fails open there.

## Target Behavior

The scan matches the lowercased path against the unchanged pattern. A path
is a hit exactly when its lowercase form matched before, so:

- every path that matched before still matches (the pattern string is
  identical, and a lowercase path lowercases to itself);
- the new hits are the case variants of old hits (`.ENV`, `X.PEM`,
  `Secrets/token`, `ID_RSA`, `Server.Key`, ...) and nothing else;
- the `FAIL:` line prints the path as git lists it, not its lowercase form,
  so the fix command names the real file.

`KEYS.md`, `ENVIRONMENT.md` and `Docs/Envelope.md` stay clean, as their
lowercase forms already were.

## Affected Users

- Agents and humans committing or pushing through `harness-git-commit` and
  `harness-git-push`, in this repository and in every consumer repository
  that installs `scripts/secret-scan.sh`.

## Affected Product Docs

- None under `docs/product/` (this repository has no product contract).
  `scripts/README.md` describes the scan and gains "case-insensitive".

## Non-Goals

- Changing the pattern string, adding or removing alternatives.
- Scanning file contents.
- Unicode case folding. The fold is ASCII-only (`LC_ALL=C`), so a name like
  `İD_RSA` (U+0130) is not a hit; every alternative in the pattern is ASCII.
- Cutting the secret-scan header comment (ledger row
  `comment-asserts-behavior`, a separate tiny pull).
