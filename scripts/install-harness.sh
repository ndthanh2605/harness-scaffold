#!/usr/bin/env bash
# Shell conventions: scripts/README.md (bash 3.2).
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
      --with-scout       Also install the scout hook: search results in Claude
                         Code then name the function or class around each hit.
                         Adds one entry to .claude/settings.json and keeps the
                         rest of that file. Needs Python 3.9+; downloads
                         nothing. --update refreshes the hook where it is
                         installed, without this option.
      --dry-run          Show what would change without writing files.
  -h, --help             Show this help.

Safety:
  CLAUDE.md and .gitattributes are always merged safely by marker and are
  never a reason to prompt. If docs/ or scripts/ already exist, interactive
  installs ask whether to merge missing files, override after backup, or
  stop. Non-interactive installs stop unless --merge or --override is
  provided.

Source:
  Run from a checkout of the harness, the installer copies that checkout's
  files and downloads nothing. Run any other way (curl | bash), it downloads
  each file from $HARNESS_SOURCE_BASE_URL/<path>; unset, that is the moving
  main branch. To pin a version, check out a commit and run from there, or
  give curl and HARNESS_SOURCE_BASE_URL the same commit SHA or tag, as below.

Examples:
  scripts/install-harness.sh
  scripts/install-harness.sh --directory /path/to/project --yes
  scripts/install-harness.sh ./my-project --force
  scripts/install-harness.sh ./my-project --update --dry-run
  # Pinned: the script and every file it fetches come from one commit
  base=https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/<commit>
  curl -fsSL "$base/scripts/install-harness.sh" | HARNESS_SOURCE_BASE_URL="$base" bash -s -- --yes
  curl -fsSL "$base/scripts/install-harness.sh" | HARNESS_SOURCE_BASE_URL="$base" bash -s -- --update --yes
  # Moving: whatever is on main now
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
  { : < /dev/tty > /dev/tty; } 2>/dev/null
}

prompt_tty() {
  printf '%s' "$1" > /dev/tty
}

read_tty() {
  local value
  IFS= read -r value < /dev/tty
  printf '%s\n' "$value"
}

# Drops the trailing newlines of REPLY, as $( ) does to what it captures.
chomp_reply() {
  while [ "${REPLY%$'\n'}" != "$REPLY" ]; do REPLY="${REPLY%$'\n'}"; done
}

# Sets REPLY to path $1 made absolute.
expand_path() {
  case "$1" in
    "~")
      REPLY="$HOME"
      ;;
    \~/*)
      REPLY="$HOME/${1#\~/}"
      ;;
    /*)
      REPLY="$1"
      ;;
    [A-Za-z]:[/\\]*)
      # A Windows drive path: absolute where cygpath exists (Git Bash, MSYS2,
      # Cygwin); elsewhere it is an ordinary relative name.
      if command -v cygpath >/dev/null 2>&1; then
        REPLY="$(exec cygpath -u "$1")" && [ -n "$REPLY" ] \
          || fail "cygpath could not convert the drive path: $1"
      else
        REPLY="$PWD/$1"
      fi
      ;;
    *)
      REPLY="$PWD/$1"
      ;;
  esac
  chomp_reply
}

# Enters folder $1 logically, then with `cd -P .`: the same folder as `cd`
# then `pwd -P`. leave_dir goes back to the folder the script was in.
HERE=""
enter_physical() {
  HERE="$PWD"
  cd "$@" && cd -P .
}
leave_dir() {
  cd -- "$HERE" 2>/dev/null || PWD="$HERE"
}

# Sets REPLY to the physical path of folder $1, or to "" when it cannot be
# entered, as `$(CDPATH='' cd -- "$1" 2>/dev/null && pwd -P)` would.
physical_dir() {
  REPLY=""
  if CDPATH='' enter_physical -- "$1" 2>/dev/null; then REPLY="$PWD"; fi
  leave_dir
}

# Sets PARENT and BASE to what dirname and basename print for $1.
split_path() {
  local p="$1"
  while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p="${p%/}"; done
  case "$p" in
    /) PARENT=/ BASE=/ ;;
    */*)
      BASE="${p##*/}" PARENT="${p%/*}"
      while [ "${#PARENT}" -gt 1 ] && [ "${PARENT%/}" != "$PARENT" ]; do PARENT="${PARENT%/}"; done
      [ -n "$PARENT" ] || PARENT=/ ;;
    *) PARENT=. BASE="$p" ;;
  esac
}

# Sets REPLY to $1 with its parent folder resolved.
make_absolute_parent() {
  split_path "$1"
  [ -d "$PARENT" ] || fail "Parent directory does not exist: $PARENT"
  enter_physical "$PARENT" || exit 1
  REPLY="$PWD/$BASE"
  leave_dir
  chomp_reply
}

# Create the folder that will hold file $1.
make_parent() {
  local dir="${1%/*}"
  [ -d "$dir" ] || mkdir -p "$dir"
}

# Copies $1 (relative to the target) into this run's backup folder and sets
# REPLY to the path of the copy. The folder ignores itself, so `git add -A` in
# the project does not stage it and the project's .gitignore stays as it is.
# The folder is named when the first file is backed up: most runs back up
# nothing and start no date.
backup_file() {
  [ -n "$BACKUP_DIR" ] || BACKUP_DIR="$BACKUP_ROOT/$(exec date +%Y%m%d%H%M%S)"  # printf %(...)T needs bash 4.2
  local backup="$BACKUP_DIR/$1"
  make_parent "$backup" || return 1
  [ -e "$BACKUP_ROOT/.gitignore" ] || printf '*\n' > "$BACKUP_ROOT/.gitignore" || return 1
  cp -p "$TARGET_DIR/$1" "$backup" || return 1
  REPLY="${backup#"$TARGET_DIR"/}"
}

# Sets REPLY to the text of file $1 with every CR taken out. Fails for a file
# bash cannot hold whole (one with a NUL byte) or cannot read; the caller then
# reads it with other tools.
# READ_CR: 1 when the file held a CR.
READ_CR=0
read_text() {
  REPLY="" READ_CR=0
  [ -f "$1" ] && [ -r "$1" ] || return 1
  ! IFS= read -r -d '' REPLY < "$1" || return 1  # read stopped at a NUL byte
  case "$REPLY" in *$'\r'*) READ_CR=1; REPLY="${REPLY//$'\r'/}" ;; esac
}

# --- What --update takes out of use -------------------------------------------
# Every version of a managed file was committed in this repository, so a file of
# the project that matches none of them holds edits of the project. This needs no
# record in the project, and works for installs of any age. Without the full
# history (remote source, download, shallow clone) the summary says so.

# HISTORY: git's raw lines (":<mode> <mode> <blob> <blob> <status>\t<path>"), one
# per file a commit changed, so the blob after the status's space is a committed
# version of that path. Kept as git prints it, unsorted: a blob is looked for,
# never listed in order.
HISTORY=""
EDITED=""   # the replaced files that held edits, one per line
load_history() {
  [ "$SOURCE_MODE" = "local" ] || return 0
  # Git of this run reads the source repository from here on, not the one a
  # caller such as a hook names. No git before this point needs them, and no
  # other program the installer starts reads them.
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
  local probe
  # Fails outside a git repository; the prefix is a path inside some other one.
  probe="$(exec git -C "$SOURCE_ROOT" rev-parse --show-prefix --is-shallow-repository 2>/dev/null)" || return 0
  [ "$probe" = $'\nfalse' ] || return 0
  HISTORY="$(exec git -C "$SOURCE_ROOT" -c log.showRoot=true -c core.quotePath=false \
    log --all -m --raw --no-abbrev --no-renames --no-color --format= 2>/dev/null)" || HISTORY=""
}

was_shipped() {  # $1 = path; true if the target's file, CRs taken out, is a committed version of it
  local blob
  if read_text "$TARGET_DIR/$1" && [ "${REPLY%$'\n'}" != "$REPLY" ]; then
    case "$READ_CR$TARGET_BLOBS" in
      0*$'\n'"$1"$'\t'*)
        # Without a CR the text is the file's bytes, which load_same_as_source
        # has hashed already, and nothing has written the file since.
        blob="${TARGET_BLOBS#*$'\n'"$1"$'\t'}"; blob="${blob%%$'\n'*}" ;;
      *)  # The here-string adds back the final newline taken off here.
        blob="$(exec git -C "$SOURCE_ROOT" hash-object --stdin 2>/dev/null <<< "${REPLY%$'\n'}")" || return 1 ;;
    esac
  else  # a NUL byte, or no final newline, which a here-string cannot give
    blob="$(tr -d '\r' < "$TARGET_DIR/$1" | git -C "$SOURCE_ROOT" hash-object --stdin 2>/dev/null)" || return 1
  fi
  # Only the new blob is followed by a space, one status letter and a tab; a
  # deleted file's new blob is all zeros, which no file hashes to.
  case "$HISTORY"$'\n' in *" $blob "?$'\t'"$1"$'\n'*) return 0 ;; esac
  return 1
}

history_of() {  # $1 = path; prints every committed version of it, one after the other
  awk -F '\t' -v p="$1" '$2 == p { split($1, m, " "); if (m[4] !~ /^0+$/ && !seen[m[4]]++) print m[4] }' <<< "$HISTORY" \
    | git -C "$SOURCE_ROOT" cat-file --batch 2>/dev/null
}

note_edited() {  # $1 = path, $2 = note
  EDITED="$EDITED$1${2:-}"$'\n'
}

# The managed block of the target's CLAUDE.md, against the block of the source
# (text $1) and of every committed version.
claude_block_was_shipped() {
  { printf '%s' "$1"; history_of CLAUDE.md; } | awk -v target="$TARGET_DIR/CLAUDE.md" '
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
# Sets REPLY to the lines. The names come from one pipeline that also sorts them
# (as LC_ALL=C sort: byte order), and the loop runs in this shell.
retired_files() {
  local path list out=""
  list="$(history_of scripts/install-harness.sh | LC_ALL=C awk -v current="$MANIFEST_TARGETS" '
    BEGIN { n = split(current, c, "\n"); for (i = 1; i <= n; i++) seen[c[i]]; seen["CLAUDE.md"]; seen[""] }
    { sub(/\r$/, "") }
    /^done <<.EOF.$/ { list = 1; next }
    $0 == "EOF" { list = 0 }
    list { sub(/^.*:/, ""); if (!($0 in seen)) { seen[$0]; name[++k] = $0 } }
    END {
      for (i = 2; i <= k; i++) {  # insertion sort, compared as strings
        v = name[i]
        for (j = i - 1; j > 0 && (name[j] "") > (v ""); j--) name[j + 1] = name[j]
        name[j + 1] = v
      }
      for (i = 1; i <= k; i++) print name[i]
    }
  ')"
  REPLY=""
  [ -n "$list" ] || return 0
  # was_shipped sets REPLY too, so the lines gather in out. The files may have
  # been replaced since load_same_as_source hashed them.
  TARGET_BLOBS=$'\n'
  while IFS= read -r path; do
    [ -f "$TARGET_DIR/$path" ] || continue
    if was_shipped "$path"; then
      out="$out$path"$'\n'
    else
      case "$path" in .claude/skills/*) out="$out$path (edited by the project)"$'\n' ;; esac
    fi
  done <<< "$list"
  REPLY="${out%$'\n'}"
}

report_update() {
  if [ -z "$HISTORY" ]; then
    [ "$UPDATED" -eq 0 ] || log "Note: cannot tell which of the replaced files held edits of this project, or which retired files are left: the harness source has no full git history. Compare the replaced files with their backups, or run --update from a full clone of the harness."
    return 0
  fi
  local retired line count from=", from the backup" nl=$'\n'
  if [ -n "$EDITED" ]; then
    # Every line of EDITED ends in a newline: count them, as grep -c '' would.
    count="${EDITED//[!$nl]/}"
    [ "$DRY_RUN" -eq 0 ] || from=""
    log ""
    log "Warning: ${#count} file(s) below held edits of this project, which the new version does not have. Move what you still need to a file the harness does not manage$from."
    while IFS= read -r line; do printf 'edited   %s\n' "$line"; done <<< "${EDITED%$'\n'}"
  fi
  retired_files
  retired="$REPLY"
  if [ -n "$retired" ]; then
    log ""
    log "Note: the harness no longer ships the file(s) below. They were left in place; delete those the project does not use."
    while IFS= read -r line; do printf 'retired  %s\n' "$line"; done <<< "$retired"
  fi
}

# One temporary file, reused by every remote --update download and removed at
# exit, so an update does not create and delete one per manifest file.
DOWNLOAD_TMP=""
download_tmp() {
  if [ -z "$DOWNLOAD_TMP" ]; then
    DOWNLOAD_TMP="$(exec mktemp)"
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

  if in_list "$NEW_FILES" "$tgt_relative"; then
    if [ "$PRECOPIED" -eq 0 ]; then
      make_parent "$target"
      write_source_file "$src_relative" "$target"
    fi
    log "created  $tgt_relative"
    CREATED=$((CREATED + 1))
    return
  fi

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
        backup_file "$tgt_relative"
        backup="$REPLY"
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

# The files a local install creates (no target file yet, same path in the
# source), copied before the loop in one tar pipe instead of a mkdir and a cp
# each; copy_file then only logs them, in manifest order. When tar fails,
# copy_file copies them one by one as before, so the file that cannot be written
# stops the install with its own error. The list stops at a missing source file,
# where copy_file fails as before.
# Path lists below are newline-separated strings, not associative arrays: the
# installer runs under macOS /bin/bash 3.2 (curl | bash), which has none.
NEW_FILES=$'\n'
PRECOPIED=0
in_list() { case "$1" in *$'\n'"$2"$'\n'*) return 0 ;; *) return 1 ;; esac; }
precopy_new_files() {
  [ "$SOURCE_MODE" = "local" ] && [ "$DRY_RUN" -eq 0 ] || return 0
  local r t
  local -a files=()
  for r in "$@"; do
    t="$TARGET_DIR/$r"
    if [ -e "$t" ] || [ -L "$t" ]; then continue; fi
    [ -f "$SOURCE_ROOT/$r" ] || break
    NEW_FILES="$NEW_FILES$r"$'\n'
    files+=("$r")
  done
  [ "${#files[@]}" -gt 0 ] || return 0
  # -h follows a linked source file, as cp does; -p keeps the mode, as cp -p.
  if tar -C "$SOURCE_ROOT" -chf - "${files[@]}" 2>/dev/null \
     | tar -C "$TARGET_DIR" -xpf - 2>/dev/null; then
    PRECOPIED=1
  fi
}

# Managed files whose target bytes equal the source's, found for a local --update
# by one git hash-object over every pair instead of a cmp per file. A pair missing
# here is compared by same_ignoring_cr as before.
SAME_AS_SOURCE=$'\n'
TARGET_BLOBS=$'\n'  # "<path>\t<blob>" lines: the target files that hash-object read
load_same_as_source() {
  [ "$SOURCE_MODE" = "local" ] && [ "$CONFLICT_ACTION" = "update" ] || return 0
  command -v git >/dev/null 2>&1 || return 0
  local -a rel=() files=() ids=()
  local r i id
  for r in "$@"; do
    [ -f "$SOURCE_ROOT/$r" ] && [ -f "$TARGET_DIR/$r" ] || continue
    rel+=("$r")
    files+=("$SOURCE_ROOT/$r" "$TARGET_DIR/$r")
  done
  [ "${#rel[@]}" -gt 0 ] || return 0
  while IFS= read -r id; do ids+=("$id"); done < <(exec git hash-object --no-filters -- "${files[@]}" 2>/dev/null)
  [ "${#ids[@]}" -eq "${#files[@]}" ] || return 0
  for i in "${!rel[@]}"; do
    [ "${ids[2*i]}" != "${ids[2*i+1]}" ] || SAME_AS_SOURCE="$SAME_AS_SOURCE${rel[i]}"$'\n'
    TARGET_BLOBS="$TARGET_BLOBS${rel[i]}"$'\t'"${ids[2*i+1]}"$'\n'
  done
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

  if in_list "$SAME_AS_SOURCE" "$tgt_relative" || same_ignoring_cr "$source" "$target"; then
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
    backup_file "$tgt_relative"
    backup="$REPLY"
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

# True when files $1 and $2 hold the same bytes once every CR is taken out.
# Compared by bash, unless read_text cannot hold one of them.
same_ignoring_cr() {
  local first
  if read_text "$1"; then
    first="$REPLY"
    if read_text "$2"; then
      [ "$first" = "$REPLY" ]
      return
    fi
  fi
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
    # Local mode is chosen only when this file exists.
    source_claude="$SOURCE_ROOT/CLAUDE.md"
  else
    source_claude="$(exec mktemp)"
    curl -fsSL "$SOURCE_BASE_URL/CLAUDE.md" -o "$source_claude" \
      || fail "Could not download $SOURCE_BASE_URL/CLAUDE.md"
  fi

  # One awk reads the managed block of the source and the target. It prints
  # "<both> <n>": both is 1 when the target has a BEGIN and an END marker, n is
  # the number of lines of the block. Then the block, then, when both is 1, the
  # target with its block replaced. The x keeps trailing newlines from $( ).
  # A target with a NUL byte, which a bash string cannot hold, gets its merged
  # text written to a file instead, as every target did before.
  local scan=/dev/null text="" merged_file="" out both n block="" merged i=0
  if [ -f "$target" ] && [ -r "$target" ]; then
    scan="$target"
    if read_text "$target"; then
      text="$REPLY"
    else
      merged_file="${target}.harness-tmp"
      [ "$DRY_RUN" -eq 0 ] || merged_file="$(exec mktemp)"  # the dry run writes outside the project
    fi
  fi
  out="$(exec awk -v src="$source_claude" -v merged="$merged_file" '
    function put(l) { if (merged == "") print l; else print l > merged }
    BEGIN {
      while ((r = (getline line < src)) > 0) {
        if (line ~ /<!-- HARNESS:BEGIN -->/) f = 1
        if (f) block[++n] = line
        if (line ~ /<!-- HARNESS:END -->/) f = 0
      }
      if (r < 0) { bad = 1; exit 2 }  # END runs after an exit in BEGIN
      close(src)
    }
    { t[++m] = $0 }
    /<!-- HARNESS:BEGIN -->/ { b = 1 }
    /<!-- HARNESS:END -->/ { e = 1 }
    END {
      if (bad) exit 2
      printf "%d %d\n", (b && e), n
      for (i = 1; i <= n; i++) print block[i]
      if (b && e) {
        for (j = 1; j <= m; j++) {
          if (t[j] ~ /<!-- HARNESS:BEGIN -->/) { inblock = 1; for (i = 1; i <= n; i++) put(block[i]); continue }
          if (t[j] ~ /<!-- HARNESS:END -->/) { inblock = 0; continue }
          if (!inblock) put(t[j])
        }
        if (merged != "") close(merged)
      }
      printf "x"
    }
  ' "$scan")"
  [ "$SOURCE_MODE" = "local" ] || rm -f "$source_claude"
  out="${out%x}"
  both="${out%% *}"
  n="${out%%$'\n'*}" n="${n#* }"
  out="${out#*$'\n'}"
  while [ "$i" -lt "$n" ]; do
    block="$block${out%%$'\n'*}"$'\n'
    out="${out#*$'\n'}"
    i=$((i + 1))
  done
  merged="$out"
  [ "$n" -gt 0 ] || fail "Source CLAUDE.md has no HARNESS:BEGIN/END block"

  if [ ! -e "$target" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      log "create   CLAUDE.md"
    else
      make_parent "$target"
      # The mode cp gave it from the 0600 temporary file this used to be.
      (umask u-x,go-rwx; printf '%s' "$block" > "$target")
      log "created  CLAUDE.md"
    fi
    CREATED=$((CREATED + 1))
    return
  fi

  if [ "$both" = 1 ]; then
    if [ -n "$HISTORY" ] && ! claude_block_was_shipped "$block"; then
      note_edited CLAUDE.md " (inside the managed block)"
    fi
    local same=0
    if [ -n "$merged_file" ]; then
      ! same_ignoring_cr "$merged_file" "$target" || same=1
    elif [ "${merged//$'\r'/}" = "$text" ]; then
      same=1
    fi
    if [ "$same" -eq 1 ]; then
      [ -z "$merged_file" ] || rm -f "$merged_file"
      log "skip     CLAUDE.md (managed block already current)"
      SKIPPED=$((SKIPPED + 1))
      return
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      [ -z "$merged_file" ] || rm -f "$merged_file"
      log "merge    CLAUDE.md (replace managed block; content outside untouched)"
    else
      local backup
      backup_file CLAUDE.md
      backup="$REPLY"
      [ -n "$merged_file" ] || printf '%s' "$merged" > "${target}.harness-tmp"
      mv "${target}.harness-tmp" "$target"
      log "merged   CLAUDE.md (replaced managed block, backup: $backup)"
    fi
    UPDATED=$((UPDATED + 1))
  else
    # Only the dry run made a file for a merge that is not done.
    [ "$DRY_RUN" -eq 0 ] || [ -z "$merged_file" ] || rm -f "$merged_file"
    if [ "$DRY_RUN" -eq 1 ]; then
      log "merge    CLAUDE.md (append managed block; existing content preserved)"
    else
      local backup
      backup_file CLAUDE.md
      backup="$REPLY"
      printf '\n%s' "$block" >> "$target"
      log "merged   CLAUDE.md (appended managed block, backup: $backup)"
    fi
    UPDATED=$((UPDATED + 1))
  fi
}

# Sets REPLY to "<first> <last>" line numbers for each managed block of file
# $1, one block per line. A marker without its partner is not a block, so the
# text next to it is kept. Every block is refreshed in place and none is
# removed: removal could pair up two lone markers, and the next run would take
# the lines between for a block.
attr_blocks() {
  REPLY="$(LC_ALL=C exec awk '
    { sub(/\r$/, "") }
    $0 == "# HARNESS:BEGIN" { b = NR; next }
    $0 == "# HARNESS:END" && b { print b, NR; b = 0 }
  ' "$1")"
}

# Sets REPLY to lines $2 to $3 of text $1, joined by newlines.
text_lines() {
  local rest="$1" i=1
  REPLY=""
  while [ "$i" -lt "$2" ]; do rest="${rest#*$'\n'}"; i=$((i + 1)); done
  while [ "$i" -lt "$3" ]; do REPLY="$REPLY${rest%%$'\n'*}"$'\n'; rest="${rest#*$'\n'}"; i=$((i + 1)); done
  REPLY="$REPLY${rest%%$'\n'*}"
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

  local blocks first last current text="" by_bash=0
  attr_blocks "$target"
  blocks="$REPLY"
  if [ -n "$blocks" ]; then
    current=1
    if read_text "$target"; then text="$REPLY" by_bash=1; fi
    while read -r first last; do
      if [ "$by_bash" -eq 1 ]; then
        text_lines "$text" "$first" "$last"
        [ "$REPLY" = "$block" ] || current=0
      else
        [ "$(head -n "$last" "$target" | tail -n +"$first" | tr -d '\r')" = "$block" ] || current=0
      fi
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
  backup_file .gitattributes
  shown="$REPLY"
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

# --- The scout hook (--with-scout) ----------------------------------------------
# Optional, so its files are not in the manifest below.
SCOUT_FILES=(scripts/scout-enrich.py scripts/scout-hook.sh)
SCOUT_PYTHON=""
# Without a Python, `py` on Windows would download and install one.
export PYTHON_MANAGER_AUTOMATIC_INSTALL=false

# The program in SCOUT_SETTINGS_PY, run as `python -c "$SCOUT_SETTINGS_PY"
# <settings.json>`, finds the interpreter and reads the file in one start of
# Python, which is slow on Windows. It prints "old" below Python 3.9. Otherwise
# it prints the real interpreter (in UTF-8, not in the code page of Windows), a
# \037, and then "present", or "add", a \037, the new text of the file and a
# "." that keeps its last newline through $( ). The entry is put into the text,
# so every other byte of the file stays as it is, and the result is parsed and
# compared before it counts. Exit 3: the file cannot be merged; the reason is
# printed after the \037. The stderr of the interpreter is hidden until it has
# printed its path, as a name that starts nothing prints there; after that it
# goes to fd 3, the installer's stderr, where the system passes fd 3 on.
SCOUT_SETTINGS_PY=""
SCOUT_STATE=""  # present or add, from check_scout
SCOUT_TEXT=""   # with add: the bytes register_scout writes
# scout_probe <settings.json>: runs the program with the first name that starts
# a Python 3.9+, in the order scripts/scout-hook.sh tries them. The Windows
# aliases fail now and then, so each name gets three tries. Sets SCOUT_PYTHON,
# SCOUT_RC to the program's exit code and REPLY to what it printed after the
# path.
scout_probe() {
  local name out exe rc names="python3 python py"
  case "${OSTYPE:-}" in msys*|cygwin*) names="py python3 python" ;; esac
  for name in $names; do
    command -v "$name" >/dev/null 2>&1 || continue
    for _ in 1 2 3; do
      rc=0
      out="$(exec "$name" -c "$SCOUT_SETTINGS_PY" "$1" 3>&2 2>/dev/null)" || rc=$?
      if [ "$rc" -eq 0 ] && [ "$out" = old ]; then continue 2; fi
      exe="${out%%$'\037'*}"
      if [ "$exe" != "$out" ] && [ -n "$exe" ]; then
        SCOUT_PYTHON="$exe" SCOUT_RC="$rc" REPLY="${out#*$'\037'}"
        return 0
      fi
    done
  done
  return 1
}
load_scout_settings() {
  IFS= read -r -d '' SCOUT_SETTINGS_PY <<'PY' || true
import os, sys

out = sys.stdout.buffer
if sys.version_info < (3, 9):
    out.write(b"old")
    sys.exit(0)
out.write(os.fsencode(sys.executable) + b"\x1f")
out.flush()
try:
    os.dup2(3, 2)
except OSError:
    pass

# Not from the current folder: a json.py of the project would run.
sys.path[:] = [p for p in sys.path if p and os.path.abspath(p) != os.getcwd()]
import json, re

path = sys.argv[1]
HOOK = "scripts/scout-hook.sh"
ENTRY = {
    "matcher": "Grep|Bash",
    "hooks": [{
        "type": "command",
        "shell": "bash",
        "command": 'f="${CLAUDE_PROJECT_DIR}/%s"; [ ! -f "$f" ] || bash "$f"' % HOOK,
        "timeout": 10,
    }],
}


def refuse(reason):
    out.write(reason.encode("ascii"))
    sys.exit(3)


def no_repeats(pairs):
    keys = [k for k, _ in pairs]
    for k in keys:
        if keys.count(k) > 1:
            refuse('the key "%s" is there twice' % ascii(k)[1:-1])
    return dict(pairs)


def parse(text):
    return json.loads(text, object_pairs_hook=no_repeats)


def skip(text, i):
    while text[i] in " \t\r\n":
        i += 1
    return i


def children(text, i):
    """Of the object or array that opens at i: {key or index: start}, the end of
    its last child (None if empty) and the place of its closing bracket."""
    decode = json.JSONDecoder().raw_decode
    starts, last, is_object = {}, None, text[i] == "{"
    i = skip(text, i + 1)
    while text[i] not in "}]":
        key = len(starts)
        if is_object:
            key, i = decode(text, i)
            i = skip(text, skip(text, i) + 1)
        starts[key] = i
        _, last = decode(text, i)
        i = skip(text, last)
        if text[i] == ",":
            i = skip(text, i + 1)
    return starts, last, i


raw = b"{}\n"
try:
    if os.path.exists(path):
        with open(path, "r+b") as f:  # r+: fails here if it cannot be written
            raw = f.read()
except OSError as e:
    refuse("it cannot be read and written (%s)" % ascii(e.strerror)[1:-1])
bom = b"\xef\xbb\xbf" if raw.startswith(b"\xef\xbb\xbf") else b""
try:
    text = raw[len(bom):].decode("utf-8")
    data = parse(text)
except ValueError as e:
    refuse("it is not valid JSON (%s)" % ascii(str(e))[1:-1])
if not isinstance(data, dict):
    refuse("it does not hold a JSON object")
hooks = data.get("hooks", {})
if not isinstance(hooks, dict):
    refuse('"hooks" is not an object')
groups = hooks.get("PostToolUse", [])
if not isinstance(groups, list):
    refuse('"hooks.PostToolUse" is not a list')
for group in groups:
    handlers = group.get("hooks") if isinstance(group, dict) else None
    for handler in handlers if isinstance(handlers, list) else []:
        if isinstance(handler, dict) and HOOK in str(handler.get("command", "")):
            out.write(b"present")
            sys.exit(0)

nl = "\r\n" if "\r\n" in text else "\n"
unit = re.search(r"^([ \t]+)\S", text, re.M)
unit = unit.group(1) if unit else "  "

at, depth = skip(text, 0), 1
starts, last, close = children(text, at)
name, value = "hooks", {"PostToolUse": [ENTRY]}
if "hooks" in data:
    at, depth = starts["hooks"], 2
    starts, last, close = children(text, at)
    name, value = "PostToolUse", [ENTRY]
    if "PostToolUse" in hooks:
        at, depth = starts["PostToolUse"], 3
        _, last, close = children(text, at)
        name, value = None, ENTRY
new = json.dumps(value, indent=unit)
if name:
    new = '"%s": %s' % (name, new)
new = nl + unit * depth + new.replace("\n", nl + unit * depth)
if last is None:
    result = text[:at + 1] + new + nl + unit * (depth - 1) + text[close:]
else:
    result = text[:last] + "," + new + text[last:]

expected = parse(text)
expected.setdefault("hooks", {}).setdefault("PostToolUse", []).append(ENTRY)
if parse(result) != expected:
    refuse("the entry could not be added without changing something else")
out.write(b"add\x1f" + bom + result.encode("utf-8") + b".")
PY
}

# Runs before the first write, so a refusal leaves the target as it was.
check_scout() {
  local folder="$TARGET_DIR/.claude"
  local settings="$folder/settings.json"
  load_scout_settings
  # It reads the file before the checks below; their messages still come first.
  scout_probe "$settings" \
    || fail "--with-scout needs Python 3.9 or newer, and none of python3, python and py starts one. Install Python, or run again without --with-scout. Nothing was written."
  [ ! -L "$settings" ] && [ ! -L "$folder" ] \
    || fail ".claude or .claude/settings.json is a link, so --with-scout does not change it. Replace the link with a regular folder or file, or run again without --with-scout. Nothing was written."
  [ ! -e "$folder" ] || { [ -d "$folder" ] && [ -w "$folder" ]; } \
    || fail ".claude in the target is not a folder that can be written, and --with-scout needs to. Nothing was written."
  [ "$SCOUT_RC" -eq 0 ] \
    || fail "--with-scout cannot add its entry to .claude/settings.json: ${REPLY:-Python failed}. Fix the file, or run again without --with-scout. Nothing was written."
  SCOUT_STATE="${REPLY%%$'\037'*}"
  if [ "$SCOUT_STATE" = add ]; then
    SCOUT_TEXT="${REPLY#*$'\037'}"
    SCOUT_TEXT="${SCOUT_TEXT%.}"
  fi
}

register_scout() {
  local settings="$TARGET_DIR/.claude/settings.json" shown
  # As check_scout found it: nothing since has written settings.json.
  if [ "$SCOUT_STATE" = "present" ]; then
    log "skip     .claude/settings.json (scout hook already registered)"
    SKIPPED=$((SKIPPED + 1))
  elif [ -e "$settings" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      log "merge    .claude/settings.json (add the scout hook; existing content preserved)"
    else
      backup_file .claude/settings.json
      shown="$REPLY"
      printf '%s' "$SCOUT_TEXT" > "$settings"
      log "merged   .claude/settings.json (added the scout hook, backup: $shown)"
    fi
    UPDATED=$((UPDATED + 1))
  else
    if [ "$DRY_RUN" -eq 1 ]; then
      log "create   .claude/settings.json"
    else
      make_parent "$settings"
      printf '%s' "$SCOUT_TEXT" > "$settings"
      log "created  .claude/settings.json (with the scout hook)"
    fi
    CREATED=$((CREATED + 1))
  fi
}

# What the hook still needs on this machine. Nothing is downloaded here.
report_scout() {
  local state
  log ""
  # CRs out, then trailing newlines, as `| tr -d '\r'` in the $( ) did.
  state="$(exec "$SCOUT_PYTHON" "$TARGET_DIR/scripts/scout-enrich.py" --status 2>/dev/null)" || state=""
  REPLY="${state//$'\r'/}"
  chomp_reply
  state="$REPLY"
  case "$state" in
    active)
      log "Scout hook: active. New Claude Code sessions in this project use it." ;;
    no-pack|no-grammars)
      log "Scout hook: installed, but not complete on this machine: files whose grammar is missing get no names. Run in the project folder:"
      [ "$state" = "no-grammars" ] || log "  \"$SCOUT_PYTHON\" -m pip install \"tree-sitter-language-pack>=2.2,<3\""
      [ "$state" = "no-grammars" ] || log "  If pip says that the system manages this Python: make a virtual environment, use its Python in both commands, and activate it before you start Claude Code."
      log "  \"$SCOUT_PYTHON\" scripts/scout-enrich.py --download-grammars   (about 25 MB from GitHub)" ;;
    *)
      log "Scout hook: installed, but its state could not be read. Run: \"$SCOUT_PYTHON\" scripts/scout-enrich.py --status" ;;
  esac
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
WITH_SCOUT=0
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
    --with-scout)
      WITH_SCOUT=1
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
# A backslash path (bash C:\...\install-harness.sh or scripts\install-harness.sh
# from PowerShell or cmd) has no "/" to split on; convert it first, or its
# folder reads as ".". Without cygpath a backslash is part of a file name.
case "$SCRIPT_PATH" in
  [A-Za-z]:[/\\]*) expand_path "$SCRIPT_PATH"; SCRIPT_PATH="$REPLY" ;;
  *\\*)
    if command -v cygpath >/dev/null 2>&1; then
      SCRIPT_PATH="$(exec cygpath -u "$SCRIPT_PATH")" && [ -n "$SCRIPT_PATH" ] \
        || fail "cygpath could not convert the script path: ${BASH_SOURCE[0]:-$0}"
    fi
    ;;
esac
split_path "$SCRIPT_PATH"
physical_dir "$PARENT"
SCRIPT_DIR="$REPLY"
SOURCE_ROOT=""
SOURCE_MODE="remote"
SOURCE_BASE_URL="${HARNESS_SOURCE_BASE_URL:-https://raw.githubusercontent.com/ndthanh2605/harness-scaffold/main}"
SOURCE_BASE_URL="${SOURCE_BASE_URL%/}"

# Read from stdin (curl | bash -s), there is no script file: $0 is "bash" and
# SCRIPT_DIR the current folder, whose parent may be a harnessed project, not
# a checkout. Only a script file can name its checkout.
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ] &&
   [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/../CLAUDE.md" ] && [ -f "$SCRIPT_DIR/../docs/HARNESS.md" ]; then
  enter_physical "$SCRIPT_DIR/.." || exit 1
  SOURCE_ROOT="$PWD"
  leave_dir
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

# A failed expand_path stops the install (fail exits) instead of passing an
# empty path, which would resolve to the current directory.
expand_path "$TARGET_INPUT"
TARGET_EXPANDED="$REPLY"
make_absolute_parent "$TARGET_EXPANDED"
TARGET_DIR="$REPLY"
BACKUP_ROOT="$TARGET_DIR/.harness-backup"
BACKUP_DIR=""  # named by backup_file, at the first backup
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

[ "$WITH_SCOUT" -eq 0 ] || check_scout

if [ "$DRY_RUN" -eq 1 ]; then
  log "Dry run: no files will be written."
elif [ ! -d "$TARGET_DIR" ]; then
  mkdir -p "$TARGET_DIR" || fail "Target directory could not be created: $TARGET_DIR"
fi

if [ ! -d "$TARGET_DIR" ]; then
  log "Target directory would be created: $TARGET_DIR"
fi

if [ -d "$TARGET_DIR" ]; then
  [ -w "$TARGET_DIR" ] || fail "Target directory is not writable: $TARGET_DIR"
else
  split_path "$TARGET_DIR"
  [ -w "$PARENT" ] || fail "Target parent directory is not writable: $PARENT"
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
# Read first and copied below, so one git call can compare every file. The
# `done <<'EOF'` line marks the list for retired_files in older versions too.
MANIFEST=()
while IFS= read -r line; do
  [ -z "$line" ] || MANIFEST+=("$line")
done <<'EOF'
.claude/skills/harness-intake/SKILL.md
.claude/skills/harness-intake/references/pstack-routing.md
.claude/skills/harness-intake/references/open-decisions.md
.claude/skills/harness-git-commit/SKILL.md
.claude/skills/harness-git-push/SKILL.md
.claude/skills/harness-git-pull/SKILL.md
.claude/skills/harness-git-worktree/SKILL.md
.claude/skills/harness-supervise/SKILL.md
.claude/skills/harness-gardener/SKILL.md
.claude/skills/harness-gardener/references/ablation.md
.claude/skills/harness-gardener/references/audit.md
.claude/skills/harness-scout/SKILL.md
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
scripts/harness-doctor.sh
scripts/list-packets.sh
.harness/README.md
.harness/quick.example
.harness/integration.example
.harness/e2e.example
.harness/platform.example
.harness/release.example
.harness/deviation-scan.example
EOF

managed=()
for line in "${MANIFEST[@]}"; do
  case "$line" in *:*) ;; *) managed+=("$line") ;; esac
done
load_same_as_source "${managed[@]}" "${SCOUT_FILES[@]}"
# The scout files are copied after the manifest, under the same condition as below.
if [ "$WITH_SCOUT" -eq 1 ] || { [ -e "$TARGET_DIR/scripts/scout-hook.sh" ] && [ "$CONFLICT_ACTION" = "update" ]; }; then
  managed+=("${SCOUT_FILES[@]}")
fi
precopy_new_files "${managed[@]}"

for line in "${MANIFEST[@]}"; do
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
done

# Before the files are copied: --update refreshes the hook only where it was.
if [ "$WITH_SCOUT" -eq 1 ] || [ -e "$TARGET_DIR/scripts/scout-hook.sh" ]; then
  ATTR_SCRIPTS="$ATTR_SCRIPTS/scripts/scout-hook.sh text eol=lf"$'\n'
  if [ "$WITH_SCOUT" -eq 1 ] || [ "$CONFLICT_ACTION" = "update" ]; then
    for scout_file in "${SCOUT_FILES[@]}"; do copy_file "$scout_file" "$scout_file"; done
  fi
fi
[ "$WITH_SCOUT" -eq 0 ] || register_scout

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

if [ "$WITH_SCOUT" -eq 1 ] && [ "$DRY_RUN" -eq 0 ]; then
  report_scout
fi
