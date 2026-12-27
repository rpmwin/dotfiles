#!/bin/bash
# SessionEnd hook: commit and push state files left uncommitted in the workspace repo.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input
LINT=${STATE_LINT:-$(dirname "$(readlink -f "$0")")/../../../bin/state_lint.py}

warn() {
  echo "$(date '+%F %R') $*" >>"$CACHE/session-end-warning"
  exit 0
}

[[ -d $WS/.git ]] || exit 0
changed=$(git -C "$WS" -c core.quotePath=false status --porcelain --no-renames -uall 2>/dev/null | cut -c4-)
[[ -z $changed ]] && exit 0
[[ -n $(git -C "$WS" ls-files -u) ]] && warn "merge conflict in $WS; nothing saved."
[[ $(git -C "$WS" branch --show-current) == main ]] || warn "uncommitted files in $WS, not on main; nothing saved."

paths=() full=()
while IFS= read -r file; do
  [[ $file =~ ^((MAP|inbox)\.md|tracks/[^\"]+\.md|journal/[^\"/]+\.md|knowledge/devices/[^\"/]+\.md|knowledge/lessons/(inbox|done)\.md)$ ]] ||
    warn "uncommitted non-state file in $WS ($file); nothing saved."
  paths+=("$file") full+=("$WS/$file")
done <<<"$changed"

out=$(python3 -I "$LINT" "${full[@]}" 2>&1) || warn "state lint failed; nothing saved: $(head -n 3 <<<"$out")"
git -C "$WS" add -- "${paths[@]}" || warn "git add failed in $WS."
if command -v gitleaks >/dev/null; then
  (cd "$WS" && gitleaks protect --staged --no-banner >/dev/null 2>&1) ||
    warn "gitleaks failed on staged state in $WS; not committed."
fi
git -C "$WS" commit -q -m "chore(state): autosave" -- "${paths[@]}" || warn "autosave commit failed in $WS."
GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=5' \
  timed 20 git -C "$WS" push -q origin main >/dev/null 2>&1 || warn "autosave committed, push failed in $WS."
exit 0
