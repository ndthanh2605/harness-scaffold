#!/usr/bin/env bash
# US-048: run the scout-skill measurement in a repository installed with
# install-harness.sh --with-scout.
#
# Usage: run.sh <target repo> <out dir> [run id ...]
#   run id: <Q1..Q4>-<A|B>-<1|2>. With none, all 16 run, interleaved
#   (A and B alternate) so that a change in load or cache hits both alike.
#
# Every run: same model, same tools, no user-level settings, hooks, MCP servers or
# skills, so the project's scout hook is the only hook. Condition B appends the
# fenced text of skill-text.md to the prompt.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
target="${1:?target repo}"
out="${2:?out dir}"
shift 2
mkdir -p "$out"

name_of() {
  case "$1" in
    Q1) echo classify_view ;;
    Q2) echo _make_landmarker ;;
    Q3) echo placements ;;
    Q4) echo load_obj_faces ;;
    *) echo "unknown question $1" >&2; exit 2 ;;
  esac
}

skill_text="$(awk '/^```text$/{f=1; next} /^```$/{f=0} f' "$here/skill-text.md")"
if [ -z "$skill_text" ]; then
  echo "no fenced text in skill-text.md" >&2
  exit 2
fi

runs=("$@")
if [ "${#runs[@]}" -eq 0 ]; then
  for rep in 1 2; do
    for q in Q1 Q2 Q3 Q4; do
      runs+=("$q-A-$rep" "$q-B-$rep")
    done
  done
fi

for id in "${runs[@]}"; do
  q="${id%%-*}"
  cond="$(echo "$id" | cut -d- -f2)"
  fn="$(name_of "$q")"
  prompt="In this repository, where is the Python function \`$fn\` defined (file and line
range), and which functions under scripts/ call it? List every calling function with
its file. Do not change any file."
  if [ "$cond" = B ]; then
    prompt="$prompt

$skill_text"
  fi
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
  python "$here/tally.py" "$out/$id.jsonl" >&2
done
