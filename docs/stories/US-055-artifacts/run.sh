#!/usr/bin/env bash
# US-055 AC4: does the harness-scout prompt still work where the scout hook is
# not installed? Same question, flags and tally as US-048, but the target has
# no scout hook, and the instruction is the fenced prompt in the shipped skill.
#
# Usage: run.sh <target repo without the hook> <out dir> [Q1..Q4 ...]
#   With no question, Q2 and Q4 run (the two with the most callers).
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
target="${1:?target repo}"
out="${2:?out dir}"
shift 2
mkdir -p "$out"

if grep -qs scout-hook "$target/.claude/settings.json" "$target/.claude/settings.local.json"; then
  echo "the target has the scout hook; AC4 needs a target without it" >&2
  exit 2
fi

name_of() {
  case "$1" in
    Q1) echo classify_view ;;
    Q2) echo _make_landmarker ;;
    Q3) echo placements ;;
    Q4) echo load_obj_faces ;;
    *) echo "unknown question $1" >&2; exit 2 ;;
  esac
}

skill_text="$(awk '/^```text$/{f=1; next} /^```$/{f=0} f' "$root/.claude/skills/harness-scout/SKILL.md")"
if [ -z "$skill_text" ]; then
  echo "no fenced text in the harness-scout skill" >&2
  exit 2
fi

qs=("$@")
[ "${#qs[@]}" -gt 0 ] || qs=(Q2 Q4)

for q in "${qs[@]}"; do
  fn="$(name_of "$q")"
  id="$q-nohook"
  prompt="In this repository, where is the Python function \`$fn\` defined (file and line
range), and which functions under scripts/ call it? List every calling function with
its file. Do not change any file.

$skill_text"
  echo "run $id ($fn)" >&2
  (
    cd "$target"
    timeout 900 claude -p "$prompt" \
      --model sonnet \
      --setting-sources project,local \
      --strict-mcp-config \
      --disable-slash-commands \
      --tools Read Grep Glob Bash \
      --allowedTools Read Grep Glob "Bash(grep:*)" "Bash(rg:*)" \
      --output-format stream-json --verbose
  ) > "$out/$id.jsonl" 2> "$out/$id.err" || echo "run $id exited $?" >&2
  python "$root/docs/stories/US-048-artifacts/tally.py" "$out/$id.jsonl" >&2
done
