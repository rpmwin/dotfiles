#!/bin/bash
# Install what the Claude Code config expects. Safe to run again.
# The plugin list lives only in claude/.claude/settings.json.
set -uo pipefail

SETTINGS="$(cd "$(dirname "$0")/.." && pwd)/claude/.claude/settings.json"
failed=()
try() { "$@" </dev/null || failed+=("$*"); }

for cmd in claude jq npx; do
  command -v "$cmd" >/dev/null || { echo "ai-setup: $cmd is missing, skipped" >&2; exit 1; }
done

try claude plugin marketplace add anthropics/claude-plugins-official
while IFS= read -r repo; do
  try claude plugin marketplace add "$repo"
done < <(jq -r '.extraKnownMarketplaces[].source.repo' "$SETTINGS")

while IFS= read -r plugin; do
  try claude plugin install "$plugin"
  try claude plugin update "$plugin"
done < <(jq -r '.enabledPlugins | to_entries[] | select(.value) | .key' "$SETTINGS")

try npx -y skills add JuliusBrussee/caveman --skill caveman --agent claude-code -g -y

# stow leaves broken links behind when a skill is removed from this repo.
mkdir -p "$HOME/.claude/skills"
find "$HOME/.claude/skills" -maxdepth 2 -type l ! -exec test -e {} \; -delete
find "$HOME/.claude/skills" -mindepth 1 -maxdepth 1 -type d -empty -delete
touch "$HOME/.claude/.i-have-adhd-always"

if [[ ${#failed[@]} -gt 0 ]]; then
  printf 'ai-setup: failed: %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "ai-setup: done"
