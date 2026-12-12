# Gardener `audit` mode

A one-shot baseline. `diff` and `sweep` find weeds by pattern; `audit`
measures what patterns miss: how fast and honest the feedback loop is, which
failures the history shows, and what each enforcement layer actually holds.
Run it once after installing the harness into a repo, or on request.

The Hard Boundary in `SKILL.md` applies unchanged. `audit` writes only its
report and `docs/GARDEN_LEDGER.md`. The items it outputs are proposals in
backlog-entry shape; filing each one goes through `harness-intake`. When the
human scopes a run as report-only, list the ledger rows under `### Ledger`
and write nothing.

Run every command from the repo root in Git Bash or a POSIX shell. `$T` is a
scratch directory outside the repo (`T="$(mktemp -d)"`).

## A1 — Feedback loop

```bash
git status --porcelain > "$T/before"
for r in quick integration e2e platform release; do
  if [ "$r" != quick ] && [ ! -f ".harness/$r" ]; then
    printf '%-11s not configured\n' "$r"; continue
  fi
  s=$(date +%s); bash scripts/validate.sh "$r" > "$T/$r.log" 2>&1; rc=$?
  printf '%-11s rc=%s %ss %s lines, %s skip lines\n' "$r" "$rc" \
    "$(( $(date +%s) - s ))" "$(wc -l < "$T/$r.log")" \
    "$(grep -c '^skip' "$T/$r.log")"
done
git status --porcelain | diff "$T/before" - && echo "tree unchanged"
```

Findings to record:

- A rung that is not configured. `quick` without `.harness/quick` is
  harness-check only, and the log says so in a `note:` line.
- A `skip` line in a rung that passed: the rung reads green while a gate did
  not run (suggested ledger id `skipped-gate-reads-green`).
- A rung over 5 minutes, or a log over 200 lines that an agent must read
  to find the failure.
- Any change between the before and after `git status`: the rung writes into
  the tree.
- Test or lint commands the project runs outside the ladder (`package.json`
  scripts, `Makefile`, `scripts/check-*`). Feedback outside the ladder is
  invisible to `validate.sh`. List them all. Run one only when its source
  shows no file write, network call, or subprocess (grep for `writeFile`,
  `fetch(`, `spawn`, `exec` and read each hit); record its rc and time, and
  repeat the `git status` comparison after it. A cheap, passing check
  outside the ladder is the easiest item to wire into `quick`.

If a rung needs network access, a device, or a long build, do not run it.
Record `not run: <reason>` and ask.

## A2 — History

```bash
git log --oneline | wc -l
git log --oneline -E -i --grep='^(fix|revert)' | wc -l
git log --format='%h %s' -E -i --grep='^(fix|revert)' | head -n 40
git log --since='6 months ago' --name-only --format= \
  | grep -v '^$' | sort | uniq -c | sort -rn | head -n 15
```

Group the fix and revert commits by the surface they repair (a script, a
module, a data file). Each group of 2 or more is a candidate ledger row:

- Reuse an existing ledger `id` when the pattern matches.
- Fill `impact` with the SHAs and one line on what broke. A fix or revert is
  a real bug, so the row meets the Step 4 promotion clause at once.
- Set `count` to the distinct files the fixes touched, as Step 4 defines it.

A high-churn file with no matching test is an `unverifiable` candidate.

## A3 — Layers

Fill one row per layer. Every row carries evidence (a path, a command and its
result, or a SHA) or `Not warranted: <reason>`. "Unknown" is not an answer:
run the command that settles it. Every count states its scope: name each
path you filtered out, in A2 too, and why.

| Layer | Question |
| --- | --- |
| shape | Do folder, module, or type boundaries make the common weeds impossible to write? |
| static | Which linters, type checks, and `harness-check.sh` rules run in `quick`? |
| testing | Which tests run in a rung? Which past fixes from A2 have a committed reproduction? |
| formal | Is there a state machine, protocol, or invariant that example tests cannot cover? |
| runtime | Do assertions, logs, or health checks catch a defect in a running build? |
| feedback | A1 results: time, size, honesty, and the gates outside the ladder. |
| judgment | What do review and `harness-supervise` catch that no check does (ledger rows with `impact` starting `L2`)? |

## A4 — Items

Output 8–12 items, ranked by impact per effort. Each item is shaped as a
backlog entry so it can be filed without rewriting:

```
### <Title>
Evidence: <A1/A2/A3 finding with path, SHA, or timing>
Suggested Improvement: <change against one named surface (skill, doc,
  template, .harness hook, decision record, or product code via a story)>
Effort: S (< 1 h) | M (< 1 day) | L (more)
Verify: <one command whose output proves the item is done>
Risk: tiny | normal | high-risk (name the hard gate if any)
```

Place each fix with the `SKILL.md` Step 5 ladder: the lowest layer that can
catch it. An item that hits an L3 category goes under `Needs human decision`
instead.

## Report

```
## Garden Report — <date> — audit <repo> @ <sha>

### Feedback (A1)
| rung | rc | time | lines | skip lines | note |
Tree unchanged: yes | no (<paths>)

### History (A2)
<N> commits, <M> fix/revert. Top churn: <file (count)>, ...

### Layers (A3)
| layer | evidence or Not warranted |

### Items (A4)
<8–12 entries>

### Needs human decision (L3)
- <item> — <which L3 category>

### Ledger
<rows added or updated; or "proposed, not written" for a report-only run>
```

Do not move the ledger's `Last sweep` for an `audit` run. It records the
pattern sweep, and an audit is not one.
