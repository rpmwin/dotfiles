#!/bin/bash
# SessionStart hook: pull the workspace repo and print the track list.
# Plain stdout becomes context. No model call.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input
[[ -n $sid && ! -f $CACHE/sessions/$sid.start ]] && date +%s >"$CACHE/sessions/$sid.start"
find "$CACHE/sessions" -type f -mtime +30 -delete 2>/dev/null

if [[ ! -f $WS/MAP.md ]]; then
  echo "Workspace: no MAP.md in $WS."
  exit 0
fi

if [[ -n $(git -C "$WS" ls-files -u 2>/dev/null) ]]; then
  echo "Workspace WARNING: merge conflict in $WS. Keep both sets of lines and ask the owner."
elif git -C "$WS" rev-parse '@{u}' >/dev/null 2>&1; then
  GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=5' \
    timed 10 git -C "$WS" pull --ff-only -q >/dev/null 2>&1 ||
    echo "Workspace WARNING: git pull --ff-only failed in $WS; state may be old."
fi

if [[ -s $CACHE/session-end-warning ]]; then
  echo "Workspace WARNING from an earlier session end:"
  tail -n 10 "$CACHE/session-end-warning"
  rm -f "$CACHE/session-end-warning"
fi

inbox_count() { awk '/^## /{s = $2} s == "Inbox" && /^- /{n++} END {print n + 0}' "$1"; }

track_line() { # project, track
  local file=$WS/tracks/$1/$2.md status updated next
  [[ -f $file ]] || { echo "- $1/$2: file missing"; return; }
  status=$(sed -n 's/^status: *\([a-z]*\).*/\1/p' "$file" | head -1)
  updated=$(sed -n 's/^updated: *\([^ ]*\).*/\1/p' "$file" | head -1)
  next=$(awk '/^## /{s = $2} s == "Next" && /^[0-9]+\. /{print; exit}' "$file" | cut -c1-160)
  echo "- $1/$2 [$status, $updated, inbox $(inbox_count "$file")] next: ${next:-none}"
}

projects=$(match_projects "$cwd")
if [[ $projects == @workspace ]]; then
  list=""
  while IFS='|' read -r name _ tracks; do
    item=$name
    if [[ $tracks != none ]]; then
      open=0
      for t in $(track_names "$name"); do
        [[ -f $WS/tracks/$name/$t.md ]] && open=$((open + $(inbox_count "$WS/tracks/$name/$t.md")))
      done
      item="$name ($tracks; inbox $open)"
    fi
    list+="${list:+, }$item"
  done < <(map_entries)
  echo "Workspace projects (tracks in $WS/tracks): $list"
elif [[ -z $projects ]]; then
  echo "Workspace: no project in $WS/MAP.md matches this folder."
else
  for project in $projects; do
    names=$(track_names "$project")
    if [[ -z $names ]]; then
      echo "Workspace project $project: no tracks yet."
      continue
    fi
    echo "Workspace project $project (files in $WS/tracks/$project/):"
    for t in $names; do track_line "$project" "$t"; done
  done
fi
exit 0
