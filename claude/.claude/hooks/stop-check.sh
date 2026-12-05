#!/bin/bash
# Stop hook: block once when a project commit is newer than the track state.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input
[[ $(field stop_hook_active) == true || -z $sid ]] && exit 0
marker=$CACHE/sessions/$sid.blocked
start=$(cat "$CACHE/sessions/$sid.start" 2>/dev/null)
[[ -f $marker || -z $start ]] && exit 0

# The named track decides; without one, any track of the folder's projects counts.
named=$(cat "$CACHE/sessions/$sid.track" 2>/dev/null)
if [[ -n $named ]]; then
  projects=${named%%/*}
else
  projects=$(match_projects "$cwd")
  [[ $projects == @workspace ]] && exit 0
fi

commit=0 newest=0 files=()
for project in $projects; do
  # The workspace repo's own commits are state writes.
  [[ $project == notebook ]] && continue
  repo=$(project_field "$project" 2)
  [[ -d $repo ]] || continue
  # shortcut: only commits by this git identity count, so pulled work is ignored.
  email=$(git -C "$repo" config user.email)
  last=$(git -C "$repo" log HEAD --branches --since="@$start +0000" \
    ${email:+"--committer=$email"} --format=%ct 2>/dev/null | sort -n | tail -n 1)
  [[ ${last:-0} -gt $commit ]] && commit=$last
  for t in $(track_names "$project"); do
    [[ -n $named && $project/$t != "$named" ]] && continue
    file=$WS/tracks/$project/$t.md
    [[ -f $file ]] || continue
    files+=("$project/$t")
    at=$(updated_epoch "$file")
    [[ ${at:-0} -gt $newest ]] && newest=$at
  done
done

# "updated" has minute precision.
[[ $commit -eq 0 || ${#files[@]} -eq 0 || $((newest + 59)) -ge $commit ]] && exit 0
touch "$marker"
target=${files[*]}
jq -n --arg r "Update ${target// / or } Status and Next, then commit." '{decision: "block", reason: $r}'
