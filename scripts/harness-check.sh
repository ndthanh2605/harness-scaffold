#!/usr/bin/env bash
#
# harness-check.sh — language-agnostic harness self-check (doc-lint).
#
# Validates the harness's OWN artifacts (stories, workpads, decisions, the test
# matrix). It needs zero product code, so it is the always-on base of
# `validate.sh quick` and gives a harness-only repo a real, green validation rung.
#
# Exit 0 = clean. Non-zero = one or more violations (all are reported, not just
# the first). It is strict on core invariants and lenient on optional/newer
# sections (checked only when present) so it stays green on pre-existing stories.
#
set -uo pipefail   # deliberately not -e: collect every violation before exiting

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

VALID_STATUS_RE='^(todo|in_progress|human_review|merging|rework|done|blocked)$'
violations=0

viol() { printf 'FAIL: %s\n' "$*" >&2; violations=$((violations + 1)); }
ok()   { printf 'ok: %s\n' "$*"; }

# First non-empty token after a '## Status' heading, whitespace-stripped.
field_status() {
  awk '{ sub(/\r$/, "") } /^## Status/{f=1; next} f && NF {print; exit}' "$1" | tr -d '[:space:]'
}

# --- Collect story packets, excluding index files and workpad siblings ---------
# Normal-lane packets live at docs/stories/ root OR directly inside an epic
# folder (docs/stories/README.md documents both). `-maxdepth 1` per location
# keeps `artifacts/` subtrees out; `-type f` keeps directories and symlinks out.
# No Status/AC-based filtering: a real packet missing `## Status` must fail.
mapfile -t normal_stories < <(
  {
    find docs/stories -maxdepth 1 -type f -name 'US-*.md' ! -name '*.workpad.md' 2>/dev/null
    for epic in docs/stories/epics/E[0-9][0-9]-*; do
      [ -d "$epic" ] || continue
      find "$epic" -maxdepth 1 -type f -name 'US-*.md' ! -name '*.workpad.md' 2>/dev/null
    done
  } | sort
)
mapfile -t hr_execplans  < <(find docs/stories -mindepth 2 -name 'execplan.md' 2>/dev/null | sort)

packet_count=$(( ${#normal_stories[@]} + ${#hr_execplans[@]} ))

# Story ID -> status, filled by check_packet; read by the closure-claim rules.
declare -A story_status=()

# The US-NNN prefix of a packet's file name, or of its high-risk bundle folder.
story_id() {
  local b="$1"
  case "$b" in */execplan.md) b="${b%/execplan.md}" ;; esac
  b="${b##*/}"
  [[ "$b" =~ ^(US-[0-9]+) ]] && printf '%s' "${BASH_REMATCH[1]}"
}

# --- Check one story packet ----------------------------------------------------
# $1 = packet file, $2 = workpad path, $3 = require_ac (1 for normal-lane story.md;
# 0 for high-risk execplan.md, whose acceptance criteria live in the workpad).
check_packet() {
  local f="$1" workpad="$2" require_ac="$3" st id
  [ -f "$f" ] || return 0

  grep -qE '^## Status' "$f" || viol "$f: missing '## Status' — add the heading and a status value from docs/templates/story.md"
  if [ "$require_ac" -eq 1 ]; then
    grep -qE '^## Acceptance Criteria' "$f" || viol "$f: missing '## Acceptance Criteria' — add the section from docs/templates/story.md with at least one AC"
  fi

  st="$(field_status "$f")"
  id="$(story_id "$f")"
  [ -z "$id" ] || story_status[$id]="$st"
  if [ -z "$st" ]; then
    viol "$f: '## Status' has no value — put one status on the line below it (todo, in_progress, human_review, merging, rework, done, blocked)"
  elif ! grep -qE "$VALID_STATUS_RE" <<< "$st"; then
    viol "$f: invalid status '$st' — use one of todo, in_progress, human_review, merging, rework, done, blocked (docs/HARNESS.md → State Machine)"
  fi

  # Workpad sibling is required only while a story is in_progress.
  if [ "$st" = "in_progress" ] && [ ! -f "$workpad" ]; then
    viol "$f: status is in_progress but workpad '$workpad' is missing — create it from docs/templates/story.workpad.md, or move the story back to todo"
  fi

  # Declared Files fence, if present, must be closed (lenient — optional section).
  # Track the 'files' fence specifically: counting all bare ``` closings would be
  # fooled by other code blocks (```bash, etc.) and miss a genuinely open fence.
  if grep -qE '^```files' "$f"; then
    awk '
      /^```files/       { infiles=1; next }
      infiles && /^```/ { infiles=0; next }
      END               { exit infiles }
    ' "$f" || viol "$f: a '\`\`\`files' fence is not closed — add a closing \`\`\` line after the last declared file"
  fi

  # A done story must not carry an unratified (open) deviation in its workpad.
  # A real entry reads "(status: open)"; the template placeholder reads
  # "(status: open | ratified)". Anchor on the closing paren so only genuine open
  # entries match — not the placeholder (the ' |' after open defeats the '\)').
  if [ "$st" = "done" ] && [ -f "$workpad" ]; then
    if grep -qiE 'status:[[:space:]]*open[[:space:]]*\)' "$workpad"; then
      viol "$workpad: a '## Deviations' entry is still open on a done story — get it ratified and set '(status: ratified)', or move the story out of done"
    fi
  fi

  # A done story must not have an '## Evidence' line that starts "Pending"
  # (after any bullet and emphasis). Fenced blocks are examples, not claims.
  if [ "$st" = "done" ] && awk '
      { sub(/\r$/, "") }
      /^[[:space:]]*(\140\140\140|~~~)/ { fence = !fence; next }
      fence   { next }
      /^## /  { ev = ($0 ~ /^## Evidence/); next }
      ev {
        l = tolower($0)
        sub(/^[[:space:]]*([-*+]|[0-9]+[.)])?[[:space:]]*[*_]*/, "", l)
        if (l ~ /^pending([^a-z0-9]|$)/) { found = 1; exit }
      }
      END     { exit !found }
    ' "$f"; then
    viol "$f: status is done but '## Evidence' still reads Pending — record the proof (commands, pushed range, CI run), or move the story out of done"
  fi
}

for f in "${normal_stories[@]:-}"; do
  [ -n "$f" ] || continue
  check_packet "$f" "${f%.md}.workpad.md" 1
done
for f in "${hr_execplans[@]:-}"; do
  [ -n "$f" ] || continue
  check_packet "$f" "$(dirname "$f")/workpad.md" 0
done

# --- Closure claims must not run ahead of the story they name (L0) ------------
# $1 = where the claim is, $2 = claim text. A story ID with no packet is skipped.
check_claim() {
  local where="$1" id st
  while IFS= read -r id; do
    st="${story_status[$id]:-}"
    if [ -z "$st" ] || [ "$st" = "done" ]; then continue; fi
    viol "$where names $id, which is $st — finish the story (status done) first, or withdraw the claim until then"
  done < <(grep -oE 'US-[0-9]+' <<< "$2" | sort -u)
}

# A backlog or archived item whose '### Status' starts with 'implemented', in
# any case and through '**' or '_' emphasis. Fenced blocks are skipped.
for bl in docs/HARNESS_BACKLOG.md docs/HARNESS_BACKLOG_ARCHIVE.md; do
  [ -f "$bl" ] || continue
  while IFS=$'\t' read -r title text; do
    check_claim "$bl: '$title' is implemented but" "$text"
  done < <(awk '
    function flush(  s) {
      s = tolower(st); gsub(/[*_]/, "", s)
      if (s ~ /^implemented/) print title "\t" st
      title = ""; st = ""
    }
    { sub(/\r$/, "") }
    /^[[:space:]]*(\140\140\140|~~~)/ { fence = !fence; next }
    fence     { next }
    /^## /    { flush(); sec = ""; next }
    /^### /   { sec = substr($0, 5); next }
    sec == "Title"  && NF && title == "" { title = $0 }
    sec == "Status" && NF { st = (st == "" ? $0 : st " " $0) }
    END       { flush() }
  ' "$bl")
done

# A ROADMAP item ticked '[x]' after a '-', '*', '+' or numbered bullet, with
# its indented continuation lines. Fenced blocks are skipped.
if [ -f docs/ROADMAP.md ]; then
  while IFS=$'\t' read -r line text; do
    check_claim "docs/ROADMAP.md:$line: ticked [x] but" "$text"
  done < <(awk '
    function flush() { if (n) print n "\t" item; n = 0; item = "" }
    { sub(/\r$/, "") }
    /^[[:space:]]*(\140\140\140|~~~)/ { flush(); fence = !fence; next }
    fence { next }
    /^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]+\[[ xX]\]/ {
      flush()
      if ($0 ~ /^[[:space:]]*([-*+]|[0-9]+[.)])[[:space:]]+\[[xX]\]/) { n = NR; item = $0 }
      next
    }
    /^[[:space:]]+[^[:space:]]/ && n { item = item " " $0; next }
    { flush() }
    END { flush() }
  ' docs/ROADMAP.md)
fi

# --- Decision records referenced in HARNESS.md must exist ----------------------
if [ -f docs/HARNESS.md ]; then
  while IFS= read -r ref; do
    [ -n "$ref" ] || continue
    [ -f "$ref" ] || viol "docs/HARNESS.md references missing decision record '$ref' — restore the record, or fix the reference to an existing docs/decisions/ file"
  done < <(grep -oE 'docs/decisions/[0-9]{4}-[a-z0-9-]+\.md' docs/HARNESS.md | sort -u)
fi

# --- Install manifest ⇄ shipped skills drift (L0) -----------------------------
# Both directions: every file under a shipped skill's directory (SKILL.md and
# any other file, e.g. a references/*.md) must be in the manifest, and every
# manifest entry under .claude/skills/ must point to a file that exists.
# Proven by tests/run.sh case_manifest_skill_file_missing; CRLF handling by
# case_crlf_manifest_and_packet.
if [ -f scripts/install-harness.sh ]; then
  mapfile -t manifest_entries < <(awk '
    { sub(/\r$/, "") }
    /^done <<.EOF.$/ { capture=1; next }
    capture && /^EOF$/ { capture=0; next }
    capture { print }
  ' scripts/install-harness.sh)

  mapfile -t manifest_skills_dir_entries < <(printf '%s\n' "${manifest_entries[@]:-}" | grep -E '^\.claude/skills/' || true)

  mapfile -t actual_skill_files < <(find .claude/skills -mindepth 2 -type f 2>/dev/null | sort)

  # Skills kept in this repository as reference only and never installed
  # downstream (retired skills). No file under their directory may be in the
  # manifest, and their files are exempt from the "must be in the manifest"
  # direction.
  local_only_skills=(
    .claude/skills/harness-git-land/SKILL.md
  )
  local_only_dirs=()
  for lo in "${local_only_skills[@]}"; do
    local_only_dirs+=("${lo%/SKILL.md}/")
  done

  for me in "${manifest_skills_dir_entries[@]:-}"; do
    [ -n "$me" ] || continue
    for lod in "${local_only_dirs[@]}"; do
      case "$me" in
        "$lod"*) viol "scripts/install-harness.sh: manifest ships local-only skill '$me' — remove it from the manifest heredoc, or drop the skill from local_only_skills in scripts/harness-check.sh if it should ship again" ;;
      esac
    done
  done

  for sf in "${actual_skill_files[@]:-}"; do
    [ -n "$sf" ] || continue
    is_local_only=0
    for lod in "${local_only_dirs[@]}"; do
      case "$sf" in "$lod"*) is_local_only=1 ;; esac
    done
    [ "$is_local_only" -eq 0 ] || continue
    grep -qxF "$sf" < <(printf '%s\n' "${manifest_skills_dir_entries[@]:-}") \
      || viol "scripts/install-harness.sh: manifest is missing '$sf' (shipped but not installed downstream) — add it to the manifest heredoc in scripts/install-harness.sh, or add its skill to local_only_skills in scripts/harness-check.sh if it must not ship"
  done

  for me in "${manifest_skills_dir_entries[@]:-}"; do
    [ -n "$me" ] || continue
    [ -f "$me" ] || viol "scripts/install-harness.sh: manifest entry '$me' does not exist in this repo — remove the entry from the manifest heredoc, or restore the file"
  done

  # Shipped files must not cite a numbered decision record: the installer ships
  # none, so every consumer would get a citation it cannot resolve. A seed entry
  # reads `src:dst`; the shipped content is `src`. CLAUDE.md is merged by marker,
  # so its HARNESS:BEGIN/END block, marker lines included, is scanned. The regex
  # avoids `\b` (not portable to BSD grep): it consumes one leading non-word char,
  # which cite_viol trims. Which numbers count is proven by case_decision_citation
  # in tests/run.sh.
  decision_cite_re='(^|[^[:alnum:]_])(decisions/[0-9]+[-a-z0-9]*(\.md)?|(decisions?|adr)( record)?[ _#-]{0,2}[0-9]+)'
  cite_viol() {  # $1 = file; stdin = grep -no lines, "<line>:<match>"
    local file="$1" ln m num
    while IFS=: read -r ln m; do
      [ -n "$ln" ] || continue
      m="${m#[^[:alnum:]]}"
      num="$(printf '%s' "$m" | grep -oE '[0-9]+' | head -n1)"
      [ "${#num}" -eq 4 ] || continue
      case "$num" in 19??|20??) continue ;; esac
      viol "$file:$ln: cites decision record '$m', which the installer does not ship — cite the docs/HARNESS.md section that states the rule instead"
    done
  }
  for me in "${manifest_entries[@]:-}"; do
    src="${me%%:*}"
    [ -n "$src" ] && [ -f "$src" ] || continue
    cite_viol "$src" < <(grep -noiE "$decision_cite_re" "$src")
  done
  if [ -f CLAUDE.md ]; then
    read -r cb ce < <(awk '/<!-- HARNESS:BEGIN -->/ && !b {b=NR} /<!-- HARNESS:END -->/ && b && !e {e=NR} END {print b+0, e+0}' CLAUDE.md)
    if [ "$cb" -gt 0 ] && [ "$ce" -ge "$cb" ]; then
      cite_viol CLAUDE.md < <(grep -noiE "$decision_cite_re" CLAUDE.md | awk -F: -v b="$cb" -v e="$ce" '$1 >= b && $1 <= e')
    fi
  fi
fi

# --- Test matrix shape ---------------------------------------------------------
if [ -f docs/TEST_MATRIX.md ]; then
  grep -qE '^## Matrix'                 docs/TEST_MATRIX.md || viol "docs/TEST_MATRIX.md: missing '## Matrix' section — restore the '## Matrix' heading above the table"
  grep -qE '^\| Story \| Contract \|'   docs/TEST_MATRIX.md || viol "docs/TEST_MATRIX.md: matrix header row not found — restore the header row starting '| Story | Contract |'"
fi

# --- Rule budget (warn only, never a violation) --------------------------------
# Prose rules cost tokens on every agent run. Over-budget files print a `warn:`
# line for harness-gardener to act on; the exit code is unaffected so an adopting
# repo with a large existing skill does not go red on install. Only the managed
# HARNESS:BEGIN/END block of CLAUDE.md is counted, not the consumer's own content.
warn() { printf 'warn: %s\n' "$*"; }
budget_or_default() {  # $1 = env value, $2 = default, $3 = env name
  case "$1" in
    '') printf '%s' "$2" ;;
    *[!0-9]*) warn "$3='$1' is not a whole number; using $2." >&2; printf '%s' "$2" ;;
    *) printf '%s' "$1" ;;
  esac
}
budget_skill="$(budget_or_default "${HARNESS_BUDGET_SKILL:-}" 200 HARNESS_BUDGET_SKILL)"
budget_claude_md="$(budget_or_default "${HARNESS_BUDGET_CLAUDE_MD:-}" 150 HARNESS_BUDGET_CLAUDE_MD)"
budget_backlog="$(budget_or_default "${HARNESS_BUDGET_BACKLOG:-}" 800 HARNESS_BUDGET_BACKLOG)"

while IFS= read -r sf; do
  [ -n "$sf" ] || continue
  n=$(wc -l < "$sf" | tr -d '[:space:]')
  [ "$n" -le "$budget_skill" ] \
    || warn "$sf: $n lines, over budget ($budget_skill). Move detail to references/ or replace prose with a check (HARNESS_BUDGET_SKILL overrides)."
done < <(find .claude/skills -mindepth 2 -maxdepth 2 -name 'SKILL.md' 2>/dev/null | sort)

if [ -f CLAUDE.md ] && grep -q 'HARNESS:BEGIN' CLAUDE.md; then
  n=$(awk '/HARNESS:BEGIN/{c=1;next} /HARNESS:END/{c=0} c' CLAUDE.md | wc -l | tr -d '[:space:]')
  [ "$n" -le "$budget_claude_md" ] \
    || warn "CLAUDE.md managed block: $n lines, over budget ($budget_claude_md). Demote prose rules to checks (HARNESS_BUDGET_CLAUDE_MD overrides)."
fi

if [ -f docs/HARNESS_BACKLOG.md ]; then
  n=$(wc -l < docs/HARNESS_BACKLOG.md | tr -d '[:space:]')
  [ "$n" -le "$budget_backlog" ] \
    || warn "docs/HARNESS_BACKLOG.md: $n lines, over budget ($budget_backlog). Move implemented and rejected items to docs/HARNESS_BACKLOG_ARCHIVE.md, leaving one index line each (HARNESS_BUDGET_BACKLOG overrides)."
fi

# --- Report --------------------------------------------------------------------
printf '\n'
if [ "$violations" -eq 0 ]; then
  ok "harness-check passed — $packet_count story packet(s) validated, no violations."
  exit 0
fi
printf 'harness-check FAILED with %d violation(s).\n' "$violations" >&2
exit 1
