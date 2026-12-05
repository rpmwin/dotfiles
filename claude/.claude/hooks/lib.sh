#!/bin/bash
# Shared helpers for the workspace hooks. Source it; it does nothing on its own.
WS=${WORKSPACE_DIR:-$HOME/dev/notebook}
CACHE=${CLAUDE_CACHE_DIR:-$HOME/.cache/claude}

# read_input: sets input, sid (safe to use in a file name) and cwd.
# shellcheck disable=SC2034  # the sourcing hook reads them
read_input() {
  input=$(cat)
  sid=$(field session_id | tr -cd 'A-Za-z0-9_-' | cut -c1-128)
  cwd=$(field cwd)
  cwd=${cwd:-$PWD}
  mkdir -p "$CACHE/sessions"
}

field() { jq -r --arg k "$1" '.[$k] // empty' <<<"$input" 2>/dev/null; }

real() { (cd "$1" 2>/dev/null && pwd -P); }

timed() { # seconds, command...
  local secs=$1 t
  shift
  t=$(command -v timeout || command -v gtimeout)
  if [[ -n $t ]]; then "$t" "$secs" "$@"; else "$@"; fi
}

# One line per map entry: name|path|tracks
map_entries() {
  awk '
    function flush() { if (name != "") print name "|" path "|" tracks }
    /^## / { flush(); name = substr($0, 4); path = ""; tracks = "" }
    /^- path:/ { sub(/^- path: */, ""); path = $0 }
    /^- tracks:/ { sub(/^- tracks: */, ""); tracks = $0 }
    END { flush() }
  ' "$WS/MAP.md" 2>/dev/null
}

project_field() { # name, column (2 path, 3 tracks)
  local value
  value=$(map_entries | awk -F'|' -v n="$1" -v c="$2" '$1 == n { print $c; exit }')
  printf '%s\n' "${value/#\~/$HOME}"
}

track_names() { # project
  local tracks
  tracks=$(project_field "$1" 3)
  [[ $tracks == none ]] || tr ',' '\n' <<<"$tracks" | tr -d ' ' | grep .
}

# match_projects <dir>: "@workspace", or the names of the projects for that folder.
match_projects() {
  local dir top main alt ws name path tracks p d best="" best_len=0 under=""
  dir=$(real "$1") || return 0
  top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)
  alt=$dir
  if [[ -n $top ]]; then
    # A linked worktree counts as its main checkout.
    main=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
    main=${main%/.git}
    [[ -d $main ]] && alt=$main${dir#"$top"}
  fi
  ws=$(real "$WS")
  for d in "$dir" "$alt"; do
    [[ -n $ws && ($d == "$ws" || $d == "$ws"/*) ]] && { echo @workspace; return 0; }
  done
  while IFS='|' read -r name path tracks; do
    p=$(real "${path/#\~/$HOME}") || continue
    [[ $path == none || -z $path ]] && continue
    for d in "$dir" "$alt"; do
      if [[ ($d == "$p" || $d == "$p"/*) && ${#p} -gt $best_len ]]; then
        best=$name best_len=${#p}
      fi
    done
    if [[ -n $top && ($p == "${alt%"${dir#"$top"}"}"/* || $p == "$top"/*) ]]; then
      under+="$name"$'\n'
    fi
  done < <(map_entries)
  if [[ -n $best ]]; then echo "$best"; else printf '%s' "$under"; fi
}

# The "updated" time of a track file, in epoch seconds.
updated_epoch() {
  sed -n 's/^updated: *\([0-9T:-]\{16\}\).*/\1/p' "$1" 2>/dev/null | head -1 |
    jq -rR 'strptime("%Y-%m-%dT%H:%M") | mktime - 19800' 2>/dev/null
}
