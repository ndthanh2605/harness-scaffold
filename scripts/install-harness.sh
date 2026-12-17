#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: install-harness.sh [options] [path]

Apply the Harness v0 files and folders to a target project directory.

Options:
  -d, --directory <path>  Target directory. Defaults to the current directory.
  -y, --yes              Accept defaults and skip prompts. Needed without a
                         terminal, except with --dry-run.
      --merge            On protected-path conflict, keep existing files and
                         install only missing Harness files.
      --override         On protected-path conflict, back up and replace
                         existing Harness-owned files individually under
                         docs/ and scripts/. Non-Harness content in those
                         paths is never touched.
      --force            Overwrite existing files after backing them up.
      --update           Upgrade an existing Harness install: back up and
                         replace each managed file that differs from this
                         version; keep every seed the project already has
                         (a starter file the project fills in, such as
                         docs/TEST_MATRIX.md: a src:dst entry in this
                         script's manifest; the full list is in the
                         harness docs/ADOPTION.md, "Upgrading an Existing
                         Install"). Needs docs/HARNESS.md in the target.
                         Run from a full clone of the harness, it names the
                         replaced files that held edits of the project.
      --dry-run          Show what would change without writing files.
  -h, --help             Show this help.

Safety:
  CLAUDE.md and .gitattributes are always merged safely by marker and are
  never a reason to prompt. If docs/ or scripts/ already exist, interactive
  installs ask whether to merge missing files, override after backup, or
  stop. Non-interactive installs stop unless --merge or --override is
  provided.

Examples:
  scripts/install-harness.sh
  scripts/install-harness.sh --directory /path/to/project --yes
  scripts/install-harness.sh ./my-project --force
  scripts/install-harness.sh ./my-project --update --dry-run
  curl -fsSL https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh | bash -s -- --yes
  curl -fsSL https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main/scripts/install-harness.sh | bash -s -- --merge --yes
EOF
}

log() {
  printf '%s\n' "$*"
}

fail() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

warn_stop() {
  printf 'Warning: %s\n' "$*" >&2
  exit 1
}

# Opens the terminal: without one, /dev/tty can still look readable.
can_prompt() {
  (: < /dev/tty > /dev/tty) 2>/dev/null
}

prompt_tty() {
  printf '%s' "$1" > /dev/tty
}

read_tty() {
  local value
  IFS= read -r value < /dev/tty
  printf '%s\n' "$value"
}

expand_path() {
  case "$1" in
    "~")
      printf '%s\n' "$HOME"
      ;;
    \~/*)
      printf '%s/%s\n' "$HOME" "${1#\~/}"
      ;;
    /*)
      printf '%s\n' "$1"
      ;;
    [A-Za-z]:[/\\]*)
      # A Windows drive path: absolute where cygpath exists (Git Bash, MSYS2,
      # Cygwin); elsewhere it is an ordinary relative name.
      if command -v cygpath >/dev/null 2>&1; then
        local unix_path
        unix_path="$(cygpath -u "$1")" && [ -n "$unix_path" ] \
          || fail "cygpath could not convert the drive path: $1"
        printf '%s\n' "$unix_path"
      else
        printf '%s/%s\n' "$PWD" "$1"
      fi
      ;;
    *)
      printf '%s/%s\n' "$PWD" "$1"
      ;;
  esac
}

make_absolute_parent() {
  local path="$1"
  local parent
  parent="$(dirname "$path")"
  [ -d "$parent" ] || fail "Parent directory does not exist: $parent"
  (cd "$parent" && printf '%s/%s\n' "$(pwd -P)" "$(basename "$path")")
}

# Create the folder that will hold file $1. Uses bash builtins and calls mkdir
# only for a folder that is missing: each process is slow on Git Bash, and
# this runs once per manifest file.
make_parent() {
  local dir="${1%/*}"
  [ -d "$dir" ] || mkdir -p "$dir"
}

# Copies $1 (relative to the target) into this run's backup folder and prints
# the path of the copy. The folder ignores itself, so `git add -A` in the
# project does not stage it and the project's .gitignore stays as it is.
backup_file() {
  local backup="$BACKUP_DIR/$1"
  # Each step stops the function itself: bash turns `set -e` off inside $( ).
  make_parent "$backup" || return 1
  [ -e "$BACKUP_ROOT/.gitignore" ] || printf '*\n' > "$BACKUP_ROOT/.gitignore" || return 1
  cp -p "$TARGET_DIR/$1" "$backup" || return 1
  printf '%s\n' "${backup#"$TARGET_DIR"/}"
}

# --- What --update takes out of use -------------------------------------------
# Every version of a managed file was committed in this repository, so a file of
# the project that matches none of them holds edits of the project. This needs no
# record in the project, and works for installs of any age. Without the full
# history (remote source, download, shallow clone) the summary says so.

source_git() {
  (unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE; git -C "$SOURCE_ROOT" "$@" 2>/dev/null)
}

HISTORY=""  # "<blob> <path>" lines, one per committed version of each file
EDITED=""   # the replaced files that held edits, one per line
load_history() {
  [ "$SOURCE_MODE" = "local" ] || return 0
  # Fails outside a git repository; prints a path inside some other one.
  [ "$(source_git rev-parse --show-prefix || echo none)" = "" ] || return 0
  [ "$(source_git rev-parse --is-shallow-repository)" = "false" ] || return 0
  HISTORY="$(source_git -c log.showRoot=true -c core.quotePath=false \
    log --all -m --raw --no-abbrev --no-renames --no-color --format= \
    | awk -F '\t' '{ split($1, m, " "); if (m[4] !~ /^0+$/) print m[4], $2 }' | LC_ALL=C sort -u)" || HISTORY=""
}

was_shipped() {  # $1 = path; true if the target's file is a committed version of it
  local blob
  blob="$(tr -d '\r' < "$TARGET_DIR/$1" | source_git hash-object --stdin)" || return 1
  grep -qxF -- "$blob $1" <<< "$HISTORY"
}

history_of() {  # $1 = path; prints every committed version of it, one after the other
  awk -v p="$1" 'substr($0, index($0, " ") + 1) == p { print $1 }' <<< "$HISTORY" | source_git cat-file --batch
}

note_edited() {  # $1 = path, $2 = note
  EDITED="$EDITED$1${2:-}"$'\n'
}

# The managed block of the target's CLAUDE.md, against the block of the source
# (file $1) and of every committed version.
claude_block_was_shipped() {
  { cat "$1"; history_of CLAUDE.md; } | awk -v target="$TARGET_DIR/CLAUDE.md" '
    function block(l) {  # true when l ends a block, which is then in text
      sub(/\r$/, "", l)
      if (l ~ /<!-- HARNESS:BEGIN -->/) { inside = 1; text = "" }
      if (!inside) return 0
      text = text l "\n"
      if (l !~ /<!-- HARNESS:END -->/) return 0
      inside = 0
      return 1
    }
    BEGIN { while ((getline line < target) > 0) if (block(line)) { want = text; break } }
    block($0) && text == want { found = 1 }
    END { exit !found }
  '
}

# Files an older manifest named and this one does not, still in the target. A
# file outside .claude/skills/ that differs from what was shipped is the
# project's own now (its README.md, for example) and is not named.
retired_files() {
  local path
  history_of scripts/install-harness.sh | awk -v current="$MANIFEST_TARGETS" '
    BEGIN { n = split(current, c, "\n"); for (i = 1; i <= n; i++) seen[c[i]]; seen["CLAUDE.md"]; seen[""] }
    { sub(/\r$/, "") }
    /^done <<.EOF.$/ { list = 1; next }
    $0 == "EOF" { list = 0 }
    list { sub(/^.*:/, ""); if (!($0 in seen)) { seen[$0]; print } }
  ' | LC_ALL=C sort | while IFS= read -r path; do
    [ -f "$TARGET_DIR/$path" ] || continue
    if was_shipped "$path"; then
      printf '%s\n' "$path"
    else
      case "$path" in .claude/skills/*) printf '%s (edited by the project)\n' "$path" ;; esac
    fi
  done
}

report_update() {
  if [ -z "$HISTORY" ]; then
    [ "$UPDATED" -eq 0 ] || log "Note: cannot tell which of the replaced files held edits of this project, or which retired files are left: the harness source has no full git history. Compare the replaced files with their backups, or run --update from a full clone of the harness."
    return 0
  fi
  local retired
  if [ -n "$EDITED" ]; then
    log ""
    log "Warning: $(printf '%s' "$EDITED" | grep -c '') file(s) below held edits of this project, which the new version does not have. Move what you still need to a file the harness does not manage$([ "$DRY_RUN" -eq 1 ] || printf ', from the backup')."
    printf '%s' "$EDITED" | sed 's/^/edited   /'
  fi
  retired="$(retired_files)"
  if [ -n "$retired" ]; then
    log ""
    log "Note: the harness no longer ships the file(s) below. They were left in place; delete those the project does not use."
    printf '%s\n' "$retired" | sed 's/^/retired  /'
  fi
}

# One temporary file, reused by every remote --update download and removed at
# exit, so an update does not create and delete one per manifest file.
DOWNLOAD_TMP=""
download_tmp() {
  if [ -z "$DOWNLOAD_TMP" ]; then
    DOWNLOAD_TMP="$(mktemp)"
    trap 'rm -f "$DOWNLOAD_TMP"' EXIT
  fi
}

# $1 = source-relative path (where the content comes from in this repo).
# $2 = target-relative path (where it lands in the target project). Equal for
# almost every manifest entry; they differ only for a seed file like
# docs/templates/seed/TEST_MATRIX.md, which installs AS docs/TEST_MATRIX.md
# rather than at its own source path.
copy_file() {
  local src_relative="$1"
  local tgt_relative="$2"
  local target="$TARGET_DIR/$tgt_relative"

  if [ -e "$target" ]; then
    if [ "$SOURCE_MODE" = "local" ] && [ "$SOURCE_ROOT/$src_relative" -ef "$target" ]; then
      log "skip     $tgt_relative (source file)"
      SKIPPED=$((SKIPPED + 1))
      return
    fi

    if [ "$CONFLICT_ACTION" = "update" ]; then
      update_file "$src_relative" "$tgt_relative"
      return
    fi

    if [ "$CONFLICT_ACTION" = "merge" ]; then
      log "skip     $tgt_relative (merge keeps existing file)"
      SKIPPED=$((SKIPPED + 1))
    elif [ "$FORCE" -eq 1 ]; then
      if [ "$DRY_RUN" -eq 1 ]; then
        log "overwrite $tgt_relative (backup first)"
      else
        local backup
        backup="$(backup_file "$tgt_relative")"
        write_source_file "$src_relative" "$target"
        log "updated $tgt_relative (backup: $backup)"
      fi
      UPDATED=$((UPDATED + 1))
    else
      log "skip     $tgt_relative (already exists)"
      SKIPPED=$((SKIPPED + 1))
    fi
    return
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    log "create   $tgt_relative"
  else
    make_parent "$target"
    write_source_file "$src_relative" "$target"
    log "created  $tgt_relative"
  fi
  CREATED=$((CREATED + 1))
}

# --update on an existing target file. A seed (src != dst) holds the project's
# own content once installed, so it is kept. A managed file is replaced after
# a backup, unless it already matches the source: a CRLF checkout of an
# unchanged file is not a change.
update_file() {
  local src_relative="$1"
  local tgt_relative="$2"
  local target="$TARGET_DIR/$tgt_relative"

  if [ "$src_relative" != "$tgt_relative" ]; then
    log "skip     $tgt_relative (seed: project-owned)"
    SKIPPED=$((SKIPPED + 1))
    return
  fi

  local source download=""
  if [ "$SOURCE_MODE" = "local" ]; then
    source="$SOURCE_ROOT/$src_relative"
    [ -f "$source" ] || fail "Source file missing: $source"
  else
    download_tmp
    download="$DOWNLOAD_TMP"
    source="$download"
    curl -fsSL "$SOURCE_BASE_URL/$src_relative" -o "$download" \
      || fail "Could not download $SOURCE_BASE_URL/$src_relative"
  fi

  if same_ignoring_cr "$source" "$target"; then
    log "skip     $tgt_relative (already current)"
    SKIPPED=$((SKIPPED + 1))
    return
  fi

  if [ -n "$HISTORY" ] && ! was_shipped "$tgt_relative"; then
    note_edited "$tgt_relative"
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    log "update   $tgt_relative (backup first)"
    UPDATED=$((UPDATED + 1))
  else
    local backup
    backup="$(backup_file "$tgt_relative")"
    if [ -n "$download" ]; then
      # Write through the existing file so it keeps its mode; mktemp's 0600
      # must not reach the target.
      cat "$download" > "$target"
      case "$src_relative" in *.sh) chmod +x "$target" ;; esac
    else
      cp -p "$source" "$target"
    fi
    log "updated $tgt_relative (backup: $backup)"
    UPDATED=$((UPDATED + 1))
  fi
}

same_ignoring_cr() {
  cmp -s "$1" "$2" && return 0
  cmp -s <(tr -d '\r' < "$1") <(tr -d '\r' < "$2")
}

write_source_file() {
  local relative="$1"
  local target="$2"

  if [ "$SOURCE_MODE" = "local" ]; then
    local source="$SOURCE_ROOT/$relative"
    [ -f "$source" ] || fail "Source file missing: $source"
    cp -p "$source" "$target"
    return
  fi

  local url="$SOURCE_BASE_URL/$relative"
  curl -fsSL "$url" -o "$target" || fail "Could not download $url"
  # curl drops the source mode; restore +x for shell scripts so an installed
  # scripts/*.sh (e.g. validate.sh) is runnable. Local installs use cp -p above
  # and already preserve the bit. .harness/*.example stay non-executable.
  case "$relative" in *.sh) chmod +x "$target" ;; esac
}

# CLAUDE.md is never treated as an ordinary whole-file manifest entry: it is
# always merged by marker, regardless of --merge/--override, so existing
# project-specific content outside the HARNESS:BEGIN/END span is never lost
# (Decision 0007; this used to live only as prose in the separate
# harness-install skill, which is why it was never actually enforced here).
merge_claude_md() {
  local target="$TARGET_DIR/CLAUDE.md"

  if [ "$SOURCE_MODE" = "local" ] && [ -e "$target" ] && [ "$SOURCE_ROOT/CLAUDE.md" -ef "$target" ]; then
    log "skip     CLAUDE.md (source file)"
    SKIPPED=$((SKIPPED + 1))
    return
  fi

  local source_claude
  if [ "$SOURCE_MODE" = "local" ]; then
    source_claude="$SOURCE_ROOT/CLAUDE.md"
    [ -f "$source_claude" ] || fail "Source file missing: $source_claude"
  else
    source_claude="$(mktemp)"
    curl -fsSL "$SOURCE_BASE_URL/CLAUDE.md" -o "$source_claude" \
      || fail "Could not download $SOURCE_BASE_URL/CLAUDE.md"
  fi

  local block_file
  block_file="$(mktemp)"
  awk '
    /<!-- HARNESS:BEGIN -->/ { f=1 }
    f { print }
    /<!-- HARNESS:END -->/ { f=0 }
  ' "$source_claude" > "$block_file"
  [ "$SOURCE_MODE" = "local" ] || rm -f "$source_claude"
  [ -s "$block_file" ] || fail "Source CLAUDE.md has no HARNESS:BEGIN/END block"

  if [ ! -e "$target" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      log "create   CLAUDE.md"
    else
      mkdir -p "$(dirname "$target")"
      cp "$block_file" "$target"
      log "created  CLAUDE.md"
    fi
    CREATED=$((CREATED + 1))
    rm -f "$block_file"
    return
  fi

  if grep -q '<!-- HARNESS:BEGIN -->' "$target" && grep -q '<!-- HARNESS:END -->' "$target"; then
    if [ -n "$HISTORY" ] && ! claude_block_was_shipped "$block_file"; then
      note_edited CLAUDE.md " (inside the managed block)"
    fi
    # The dry run builds the merged file too, outside the project.
    local merged="${target}.harness-tmp"
    [ "$DRY_RUN" -eq 0 ] || merged="$(mktemp)"
    awk -v blockfile="$block_file" '
      BEGIN { n = 0; while ((getline line < blockfile) > 0) block[++n] = line; close(blockfile) }
      /<!-- HARNESS:BEGIN -->/ { inblock = 1; for (i = 1; i <= n; i++) print block[i]; next }
      /<!-- HARNESS:END -->/   { inblock = 0; next }
      !inblock { print }
    ' "$target" > "$merged"
    if same_ignoring_cr "$merged" "$target"; then
      rm -f "$merged" "$block_file"
      log "skip     CLAUDE.md (managed block already current)"
      SKIPPED=$((SKIPPED + 1))
      return
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      rm -f "$merged"
      log "merge    CLAUDE.md (replace managed block; content outside untouched)"
    else
      local backup
      backup="$(backup_file CLAUDE.md)"
      mv "$merged" "$target"
      log "merged   CLAUDE.md (replaced managed block, backup: $backup)"
    fi
    UPDATED=$((UPDATED + 1))
  else
    if [ "$DRY_RUN" -eq 1 ]; then
      log "merge    CLAUDE.md (append managed block; existing content preserved)"
    else
      local backup
      backup="$(backup_file CLAUDE.md)"
      printf '\n' >> "$target"
      cat "$block_file" >> "$target"
      log "merged   CLAUDE.md (appended managed block, backup: $backup)"
    fi
    UPDATED=$((UPDATED + 1))
  fi
  rm -f "$block_file"
}

# Prints "<first> <last>" line numbers for each managed block of file $1. A
# marker without its partner is not a block, so the text next to it is kept.
# Every block is refreshed in place and none is removed: removal could pair up
# two lone markers, and the next run would take the lines between for a block.
attr_blocks() {
  LC_ALL=C awk '
    { sub(/\r$/, "") }
    $0 == "# HARNESS:BEGIN" { b = NR; next }
    $0 == "# HARNESS:END" && b { print b, NR; b = 0 }
  ' "$1"
}

# The target's .gitattributes belongs to the project, like CLAUDE.md: only the
# block between the markers is written, in every mode. It gives the files that
# Linux bash runs LF in every checkout. The last matching line wins in git, so
# the block names only harness paths, and text=auto leaves a hook that is a
# compiled program alone. $ATTR_SCRIPTS: one line per shipped
# script, collected from the manifest.
merge_gitattributes() {
  local target="$TARGET_DIR/.gitattributes"
  local nl=$'\n' crlf=$'\r\n' block
  block="# HARNESS:BEGIN
# Managed by the harness installer, which replaces this block. Bash on Linux
# and WSL cannot run CRLF scripts, so these files get LF in every checkout.
# Keep your own rules outside the markers. A rule below the block wins over it.
/.harness/** text=auto eol=lf
${ATTR_SCRIPTS}# HARNESS:END"

  # Before the -e test, which is false for a dangling link.
  if [ -L "$target" ]; then
    log "skip     .gitattributes (symbolic link)"
    printf '%s\n' "Warning: .gitattributes is a symbolic link, which git ignores, so the LF rules were not installed. Replace the link with a regular file, then run the installer again with --update." >&2
    SKIPPED=$((SKIPPED + 1))
    return
  fi

  if [ ! -e "$target" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      log "create   .gitattributes"
    else
      printf '%s\n' "$block" > "$target"
      log "created  .gitattributes"
    fi
    CREATED=$((CREATED + 1))
    return
  fi

  local blocks first last current
  blocks="$(attr_blocks "$target")"
  if [ -n "$blocks" ]; then
    current=1
    while read -r first last; do
      [ "$(head -n "$last" "$target" | tail -n +"$first" | tr -d '\r')" = "$block" ] || current=0
    done <<< "$blocks"
    if [ "$current" -eq 1 ]; then
      log "skip     .gitattributes (managed block already current)"
      SKIPPED=$((SKIPPED + 1))
      return
    fi
  fi

  local what="append managed block; existing content preserved"
  [ -z "$blocks" ] || what="replace managed block; content outside untouched"
  if [ "$DRY_RUN" -eq 1 ]; then
    log "merge    .gitattributes ($what)"
    UPDATED=$((UPDATED + 1))
    return
  fi

  local shown backup
  shown="$(backup_file .gitattributes)"
  backup="$TARGET_DIR/$shown"
  # Written from the backup. head and tail copy the project's bytes as they
  # are; awk on Git Bash would drop every CR.
  local line="" pos=1
  IFS= read -r line < "$backup" || true
  case "$line" in *$'\r') block="${block//$nl/$crlf}"$'\r' ;; esac
  {
    while read -r first last; do
      [ -n "$first" ] || continue  # no block yet
      if [ "$first" -gt "$pos" ]; then
        head -n "$((first - 1))" "$backup" | tail -n +"$pos"
      fi
      printf '%s\n' "$block"
      pos=$((last + 1))
    done <<< "$blocks"
    tail -n +"$pos" "$backup"
    if [ -z "$blocks" ]; then
      if [ -s "$backup" ] && [ "$(tail -c 1 "$backup" | wc -l)" -eq 0 ]; then
        printf '\n'
      fi
      printf '%s\n' "$block"
    fi
  } > "$target"
  log "merged   .gitattributes ($what, backup: $shown)"
  UPDATED=$((UPDATED + 1))
}

# Note: .claude/ is not protected here because target projects may already
# use it for their own settings; new files under .claude/skills/ install
# only into matching subdirectories and never overwrite without --force.
# CLAUDE.md is deliberately NOT in this list: merge_claude_md() always
# merges it safely (by marker, never as a whole file), so its existence
# never needs a merge/override/stop decision.
check_protected_target_paths() {
  local conflicts=()

  [ -e "$TARGET_DIR/docs" ] && conflicts+=("docs/")
  [ -e "$TARGET_DIR/scripts" ] && conflicts+=("scripts/")

  [ "${#conflicts[@]}" -gt 0 ] || return 0

  local joined=""
  local item
  for item in "${conflicts[@]}"; do
    if [ -n "$joined" ]; then
      joined="$joined, $item"
    else
      joined="$item"
    fi
  done

  case "$REQUESTED_CONFLICT_ACTION" in
    merge)
      CONFLICT_ACTION="merge"
      log "Continuing with merge. Existing files will be skipped."
      return 0
      ;;
    override)
      CONFLICT_ACTION="override"
      FORCE=1
      log "Continuing with override. Existing harness-owned files will be backed up and replaced; anything else is left alone."
      return 0
      ;;
    update)
      # Already resolved, and the target checked, before this function runs.
      return 0
      ;;
    stop)
      warn_stop "target already contains protected Harness paths: $joined. Refusing to install so existing project instructions or docs are not mixed or overwritten."
      ;;
  esac

  if [ "$YES" -eq 1 ] || ! can_prompt; then
    warn_stop "target already contains protected Harness paths: $joined. Refusing to install so existing project instructions or docs are not mixed or overwritten. Use an empty target directory, or move those paths before running the installer."
  fi

  {
    printf 'Warning: target already contains protected Harness paths: %s\n' "$joined"
    printf 'Choose how to continue:\n'
    printf '  1. Merge    Copy missing Harness files and skip existing files\n'
    printf '  2. Override Back up and replace existing Harness-owned files individually; anything else under docs/ or scripts/ is left alone\n'
    printf '  3. Stop     Exit without writing files (recommended)\n'
  } > /dev/tty
  prompt_tty 'Choice [1/2/3, default 3]: '

  local choice
  choice="$(read_tty)"
  case "$choice" in
    1|m|M|merge|Merge)
      CONFLICT_ACTION="merge"
      log "Continuing with merge. Existing files will be skipped."
      ;;
    2|o|O|override|Override)
      CONFLICT_ACTION="override"
      FORCE=1
      log "Continuing with override. Existing harness-owned files will be backed up and replaced; anything else is left alone."
      ;;
    ""|3|s|S|stop|Stop)
      warn_stop "installation stopped by user."
      ;;
    *)
      warn_stop "unknown choice: $choice"
      ;;
  esac
}

TARGET_INPUT="${HARNESS_TARGET_DIR:-$PWD}"
YES=0
FORCE=0
DRY_RUN=0
REQUESTED_CONFLICT_ACTION=""
POSITIONAL_TARGET=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    -d|--directory)
      [ "$#" -ge 2 ] || fail "$1 requires a path"
      TARGET_INPUT="$2"
      shift 2
      ;;
    -y|--yes)
      YES=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    --merge)
      REQUESTED_CONFLICT_ACTION="merge"
      shift
      ;;
    --override)
      REQUESTED_CONFLICT_ACTION="override"
      shift
      ;;
    --stop)
      REQUESTED_CONFLICT_ACTION="stop"
      shift
      ;;
    --update)
      REQUESTED_CONFLICT_ACTION="update"
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    -*)
      fail "Unknown option: $1"
      ;;
    *)
      [ -z "$POSITIONAL_TARGET" ] || fail "Only one target path is supported"
      POSITIONAL_TARGET="$1"
      shift
      ;;
  esac
done

if [ "$#" -gt 0 ]; then
  [ -z "$POSITIONAL_TARGET" ] || fail "Only one target path is supported"
  POSITIONAL_TARGET="$1"
  shift
fi

[ "$#" -eq 0 ] || fail "Unexpected extra arguments"

if [ -n "$POSITIONAL_TARGET" ]; then
  TARGET_INPUT="$POSITIONAL_TARGET"
fi

SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" 2>/dev/null && pwd -P || printf '')"
SOURCE_ROOT=""
SOURCE_MODE="remote"
SOURCE_BASE_URL="${HARNESS_SOURCE_BASE_URL:-https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main}"
SOURCE_BASE_URL="${SOURCE_BASE_URL%/}"

if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/../CLAUDE.md" ] && [ -f "$SCRIPT_DIR/../docs/HARNESS.md" ]; then
  SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
  SOURCE_MODE="local"
fi

if [ "$YES" -eq 0 ] && ! can_prompt; then
  [ "$DRY_RUN" -eq 1 ] || fail "There is no terminal to ask on — add --yes to install without prompts."
elif [ "$YES" -eq 0 ]; then
  prompt_tty "Install Harness v0 into [$TARGET_INPUT]: "
  REPLY_TARGET="$(read_tty)"
  if [ -n "$REPLY_TARGET" ]; then
    TARGET_INPUT="$REPLY_TARGET"
  fi
fi

# Two steps, so a failed expand_path stops the install instead of passing an
# empty path (which would resolve to the current directory).
TARGET_EXPANDED="$(expand_path "$TARGET_INPUT")"
TARGET_DIR="$(make_absolute_parent "$TARGET_EXPANDED")"
BACKUP_ROOT="$TARGET_DIR/.harness-backup"
BACKUP_DIR="$BACKUP_ROOT/$(date +%Y%m%d%H%M%S)"
CREATED=0
UPDATED=0
SKIPPED=0
CONFLICT_ACTION="install"

# Checked before anything is written: --update replaces managed files, and a
# project that never had this harness may keep its own docs at those paths.
if [ "$REQUESTED_CONFLICT_ACTION" = "update" ]; then
  [ -f "$TARGET_DIR/docs/HARNESS.md" ] \
    || fail "--update needs an existing Harness install, and $TARGET_DIR has no docs/HARNESS.md. Install first: run without --update (add --merge if docs/ or scripts/ already exist)."
  CONFLICT_ACTION="update"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  log "Dry run: no files will be written."
elif [ ! -d "$TARGET_DIR" ]; then
  mkdir -p "$TARGET_DIR"
fi

if [ ! -d "$TARGET_DIR" ]; then
  [ "$DRY_RUN" -eq 1 ] || fail "Target directory could not be created: $TARGET_DIR"
  log "Target directory would be created: $TARGET_DIR"
fi

if [ -d "$TARGET_DIR" ]; then
  [ -w "$TARGET_DIR" ] || fail "Target directory is not writable: $TARGET_DIR"
else
  [ -w "$(dirname "$TARGET_DIR")" ] || fail "Target parent directory is not writable: $(dirname "$TARGET_DIR")"
fi

if [ -d "$TARGET_DIR" ]; then
  check_protected_target_paths
fi

if [ "$SOURCE_MODE" = "local" ]; then
  log "Harness source: $SOURCE_ROOT"
else
  command -v curl >/dev/null 2>&1 || fail "curl is required for remote installation"
  log "Harness source: $SOURCE_BASE_URL"
fi
log "Target project: $TARGET_DIR"
if [ "$CONFLICT_ACTION" = "update" ]; then
  log "Updating an existing install. Changed managed files will be backed up and replaced; seeds are kept."
  load_history
fi

merge_claude_md

ATTR_SCRIPTS=""
MANIFEST_TARGETS=""
while IFS= read -r line; do
  [ -n "$line" ] || continue
  case "$line" in
    *:*)
      src_relative="${line%%:*}"
      tgt_relative="${line#*:}"
      ;;
    *)
      src_relative="$line"
      tgt_relative="$line"
      ;;
  esac
  MANIFEST_TARGETS="$MANIFEST_TARGETS$tgt_relative"$'\n'
  copy_file "$src_relative" "$tgt_relative"
  case "$tgt_relative" in *.sh) ATTR_SCRIPTS="$ATTR_SCRIPTS/$tgt_relative text eol=lf"$'\n' ;; esac
done <<'EOF'
.claude/skills/harness-intake/SKILL.md
.claude/skills/harness-intake/references/pstack-routing.md
.claude/skills/harness-git-commit/SKILL.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-git-pull/SKILL.md
.claude/skills/harness-git-worktree/SKILL.md
.claude/skills/harness-supervise/SKILL.md
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-gardener/references/ablation.md
.claude/skills/harness-gardener/references/audit.md
.claude/skills/principle-plan-deviation/SKILL.md
.claude/skills/principle-invariant-markers/SKILL.md
.claude/skills/principle-default-posture/SKILL.md
.claude/skills/principle-enforcement-tiers/SKILL.md
docs/templates/seed/ARCHITECTURE.md:docs/ARCHITECTURE.md
docs/EVIDENCE.md
docs/FEATURE_INTAKE.md
docs/GLOSSARY.md
docs/HARNESS.md
docs/templates/seed/HARNESS_BACKLOG.md:docs/HARNESS_BACKLOG.md
docs/README.md
docs/templates/seed/TEST_MATRIX.md:docs/TEST_MATRIX.md
docs/templates/seed/GARDEN_LEDGER.md:docs/GARDEN_LEDGER.md
docs/decisions/README.md
docs/product/README.md
docs/templates/seed/stories/README.md:docs/stories/README.md
docs/templates/seed/stories/backlog.md:docs/stories/backlog.md
docs/templates/decision.md
docs/templates/feature-map.md
docs/templates/spec-intake.md
docs/templates/story.md
docs/templates/story.workpad.md
docs/templates/validation-report.md
docs/templates/high-risk-story/design.md
docs/templates/high-risk-story/execplan.md
docs/templates/high-risk-story/workpad.md
docs/templates/high-risk-story/overview.md
docs/templates/high-risk-story/validation.md
scripts/README.md
scripts/validate.sh
scripts/harness-check.sh
scripts/new-story.sh
scripts/story-worktree.sh
scripts/deviations.sh
scripts/secret-scan.sh
scripts/commit-lint.sh
.harness/README.md
.harness/quick.example
.harness/integration.example
.harness/e2e.example
.harness/platform.example
.harness/release.example
.harness/deviation-scan.example
EOF

merge_gitattributes

log ""
log "Done. Created: $CREATED, updated: $UPDATED, skipped: $SKIPPED."

if [ "$SKIPPED" -gt 0 ] && [ "$FORCE" -eq 0 ] && [ "$CONFLICT_ACTION" != "update" ]; then
  log "Existing files were left untouched. Re-run with --update to refresh managed files and keep seeds, or --force to overwrite everything with backups."
fi

if { [ "$FORCE" -eq 1 ] || [ "$CONFLICT_ACTION" = "update" ]; } && [ "$UPDATED" -gt 0 ] && [ "$DRY_RUN" -eq 0 ]; then
  log "Backups were written to: $BACKUP_DIR"
fi

if [ "$CONFLICT_ACTION" = "update" ]; then
  report_update
fi
