# Gardener `audit` mode

A one-shot baseline. `diff` and `sweep` find weeds by pattern; `audit`
measures what patterns miss: how fast and honest the feedback loop is, what an
agent can start and see, where past mistakes came from, and whether a check
would notice them today. Run it once after installing the harness into a repo,
or on request.

The Hard Boundary in `SKILL.md` applies unchanged. `audit` writes only its
report and `docs/GARDEN_LEDGER.md`. The items it outputs are proposals in
backlog-entry shape; filing each one goes through `harness-intake`. When the
human scopes a run as report-only, list the ledger rows under `### Ledger`
and write nothing.

Run every command from the root of the audited repo, in Git Bash or a POSIX
shell. Experiments happen in a clone outside the repo, never in the repo:

```bash
T="$(mktemp -d)"; echo "$T"   # set T to this path again in every new shell
git clone -q . "${T:?}/clone"
git -C "$T/clone" remote set-url --push origin none   # its origin is your repo
git -C "$T/clone" rev-parse --short HEAD              # must be the audited SHA
```

Every step ends in an answer. When one does not fit the repo, the answer is
`not run: <reason>`; an empty place in the report reads as "no problem found".

## What may run without asking

Read what a check does before its first run, including what it starts. Starting
a subprocess is no reason to skip it.

- **Run it** when it only reads the repo, writes only to the temp folder, uses
  only the loopback address, and stops the processes it starts.
- **Run it in the clone** when it writes into the repo, as a build does.
- **Ask first** when it writes anywhere else, uses the network, a device, an
  emulator or a paid service, needs a key or a login, installs something, stops
  or deletes what it did not start, or takes more than 10 minutes.

Collect the questions and ask them once. Without an answer, record
`not run: <reason>`.

## A1 — Feedback loop

### Start from the docs

Do this first: once you have read the source, you can no longer tell what the
docs leave out. If you may start a fresh agent, give it only the clone, this
section and the one above.

1. Pick a behavior that a recent commit changed, a user can see, and the rules
   above let you reach.
2. In the clone, with only the docs (`README.md`, and what `CLAUDE.md` or
   `AGENTS.md` names), start the app, reach that behavior, and look at it: a
   screen, a response, a printed result. Without an app, use what the repo
   gives its users: a command, a library call, a generated file, an install
   into an empty folder.
3. When the docs are not enough, record what you had to read or guess, and go
   on.
4. Record what the start needs and the clone lacks: untracked builds, keys,
   data, tools, settings. This lists what the audited copy holds outside git;
   another machine may hold more, so also check each path the docs name.

   ```bash
   git status --porcelain --ignored | grep -E '^(\?\?|!!)'
   ```

The answer is `reached`, `reached with help: <what>`, `stopped at: <step>`, or
`not run: <reason>`. Stop every process you started.

### Rungs

Take a rung out of the list when the rules above say to ask first. For one that
writes into the repo, run this block from `$T/clone` instead.

```bash
: "${T:?}"   # stop here when T is not set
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
- A rung its hook opted out (`skip: rung '<rung>' opted out by its hook`): put the
  rung and its reason in the report so a human can confirm the reason still holds. An
  opt-out with no reason (validate.sh adds a `warn:` line) is a finding.
- A rung over 5 minutes, or a log over 200 lines that an agent must read
  to find the failure.
- Any change between the before and after `git status`: the rung writes into
  the tree.

### Checks outside the ladder

List every test, lint or verify command that no rung runs (`package.json`
scripts, `Makefile`, `scripts/check-*`, scripts kept with a story):
`validate.sh` never shows their result. Run the ones the rules above allow;
record rc and time, and repeat the `git status` comparison after each. Before
running them, search them for absolute paths, writes and network calls. Of
scripts that proved one finished story, run those that test the product and name
the rest. A cheap,
passing one is the easiest item to wire into `quick`.

## A2 — History

### Fix groups

```bash
git rev-parse --is-shallow-repository   # true: the history is cut off, say so
git log --oneline | wc -l
git log --oneline -E -i --grep='^(fix|revert)' | wc -l
git log --format='%h %s' -E -i --grep='^(fix|revert)' | head -n 40
git log --since='6 months ago' --name-only --format= \
  | grep -v '^$' | sort | uniq -c | sort -rn | head -n 15
```

When few subjects match, the repo may name its fixes differently: pick them
from the plain `git log --oneline`. With no fixes at all, record that and go on
to A3.

Group the fix and revert commits by the surface they repair (a script, a
module, a data file). Each group of 2 or more is a candidate ledger row:

- Reuse an existing ledger `id` when the pattern matches.
- Fill `impact` with the SHAs and one line on what broke. A fix or revert is
  a real bug, so the row meets the Step 4 promotion clause at once.
- Set `count` to the distinct files the fixes touched, as Step 4 defines it. Put
  the number of fixes in `impact`: many fixes to one file count as 1.

A high-churn file with no matching test is an `unverifiable` candidate.

### Origin

For the three costliest groups, find the commit that brought the defect in and
what it was copied from; for the others write `not traced`. Start with the
earliest fix, and split a group whose defects are unrelated. This prints the commit and file that
last wrote each line the fix removed (skip the docs among them):

```bash
fix=HEAD   # the SHA of the fix
git -c core.quotePath=false diff --name-only --diff-filter=M "$fix^" "$fix" |
while read -r f; do
  git diff --no-color --no-ext-diff -U0 "$fix^" "$fix" -- "$f" |
    sed -nE 's/^@@ -([0-9]+)(,([0-9]+))? .*/\1 \3/p' |
  while read -r from n; do
    [ "$n" = 0 ] || git blame -w -M -s -f -L "$from,+${n:-1}" "$fix^" -- "$f"
  done
done
```

For a long list, put `| sed -E 's/ +[0-9]+\) .*//' | sort | uniq -c` after the last
`done`. It prints nothing for a fix that only adds lines: something was missing, so
blame the code around the addition. It skips files the fix renamed or deleted:
blame those by hand, under the old name. If the commit it names only moved or
reformatted the line, search for the text. The search also finds the source
and the copies:

```bash
line='mktemp -d'   # a distinctive part of the defect
git log --reverse --format='%h %ad %s' --date=short -S"$line"   # top: first use
git grep -nF -e "$line"                                         # live today
```

Record one origin per group; the SHA is the commit that brought the defect in:

- `copied from <path> @ <sha>`: the text was in that file earlier. Name
  every other copy that is still live; more than one is an item for A4.
- `default of <API, library or tool> @ <sha>`: the code met behavior its author
  did not choose, such as an event that is swallowed when nobody listens. Name
  the other uses of the same API that are exposed to it.
- `unknown @ <sha>`: nothing above can be shown. Say what you searched; similar
  style is not proof. If the script that produced the defect was never
  committed, that is a finding of its own.

### Put past fixes back

This shows whether anything would notice the same break today. Choose 3 to 6
fixes of product behavior, from different groups, the costliest first, and at
least one that a person or a reviewer found rather than a check. Leave out
fixes that touch only docs or tests. With fewer than 3 such fixes, use those
there are and say so.

First run the rungs and the checks outside the ladder in the clone as it is. A
check that already fails there cannot notice anything: leave it out and name
it. Then, for one fix at a time:

```bash
fix=HEAD       # the SHA of the fix
# Replace . with the files that hold the behavior, without the tests of the fix.
git diff --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ --binary \
  "$fix^" "$fix" -- . | git -C "${T:?}/clone" apply -R --3way
git -C "$T/clone" diff HEAD --stat     # read it: is the defect back?
```

Keep the tests that came with the fix in place: they are what should notice.
One experiment per clone at a time; make more clones to run them in parallel.
Run the checks in the clone (`(cd "$T/clone" && bash scripts/validate.sh quick)`),
rebuilding first if they read a build. Then clean up before the next fix:

```bash
git -C "${T:?}/clone" reset -q --hard && git -C "$T/clone" clean -fdq
```

When the patch fails or reports `with conflicts`, the fix no longer applies,
which is usual for older ones. Clean up, read the fix, bring only the defect
back with the smallest edit to today's code, and mark the row `by hand`. When
the code is gone, choose another fix.

Record which check noticed: the rung, the command outside the ladder, or
`nothing`.

- A check noticed only if its message is about this defect. One that fails
  because the tree is dirty or a file does not parse did not.
- `nothing` needs every check to have run; otherwise name those that did not.
  When the rungs are slow, start with the check closest to the defect: a rung
  that notices settles the row.
- Caught only outside the ladder: the proof exists but runs in no rung. Use the
  ledger kind `unverifiable` (suggested id `proof-outside-ladder`, `impact`
  names the command); the item is to wire the command into a rung.
- Caught by nothing: `unverifiable` too; the item is the missing check.

## A3 — Layers

Fill one row per layer. Every row carries evidence (a path, a command and its
result, or a SHA) or `Not warranted: <reason>`. "Unknown" is not an answer
here: run the command that settles it. Every count states its scope: name each
path you filtered out, in A2 too, and why.

| Layer | Question |
| --- | --- |
| shape | Do folder, module, or type boundaries make the common weeds impossible to write? |
| static | Which linters, type checks, and `harness-check.sh` rules run in `quick`? |
| testing | Which tests run in a rung? Which past fixes from A2 have a committed reproduction? |
| formal | Is there a state machine, protocol, or invariant that example tests cannot cover? |
| runtime | Do assertions, logs, or health checks catch a defect in a running build? |
| feedback | A1 results: start, time, size, honesty, and the gates outside the ladder. |
| judgment | What do review and `harness-supervise` catch that no check does (ledger rows with `impact` starting `L2`)? |

### Proof of done stories

List the kinds of output the project has, as `docs/EVIDENCE.md` names them. For
each kind, read the evidence of the two done stories that changed it last,
and ask whether it is proof for that kind and independent of the method that
made the result. Name the story and what is missing. With no done story for a
kind, say so.

```bash
grep -rlxE 'done[[:space:]]*' docs/stories --include='*.md' |
  while read -r f; do git log -1 --format="%cs $f" -- "$f"; done | sort -r | head -n 30
```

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
Start from the docs: <behavior> — <answer>
Read or guessed outside the docs: <path or fact, ...> | nothing
Missing in a fresh clone: <path, key, tool, ...> | nothing
| rung | rc | time | lines | skip lines | note |
| check outside the ladder | rc | time | needs |
Not run: <check — reason>, ... | none
Tree unchanged: yes | no (<paths>)

### History (A2)
<N> commits, <M> fix/revert. Top churn: <file (count)>, ...
| surface | fixes | what broke | origin @ sha | other live copies | ledger id |
| fix put back | how (patch, by hand) | noticed by (rung, command, nothing) |

### Layers (A3)
| layer | evidence or Not warranted |
| kind of output | stories read | fitting, independent proof? | missing |

### Items (A4)
<8–12 entries>

### Needs human decision (L3)
- <item> — <which L3 category>

### Ledger
<rows added or updated; or "proposed, not written" for a report-only run>
```

Delete `$T` once the report is written; it holds a copy of the repo.

Do not move the ledger's `Last sweep` for an `audit` run. It records the
pattern sweep, and an audit is not one.
