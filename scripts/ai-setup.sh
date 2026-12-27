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
done < <(jq -r '.enabledPlugins | to_entries[] | select(.value and .key != "claude-mem@thedotmack") | .key' "$SETTINGS")

try npx -y skills add JuliusBrussee/caveman --skill caveman --agent claude-code -g -y

# Memory. The settings come first, so excluded folders are never recorded.
# The installer turns image capture back on, so the settings are applied twice.
CM=claude-mem@17.21.0
CM_SETTINGS="$HOME/.claude-mem/settings.json"
export DO_NOT_TRACK=1 CLAUDE_MEM_SKIP_SHELL_RC=1
memory_settings() {
  mkdir -p "$HOME/.claude-mem" && chmod 700 "$HOME/.claude-mem"
  [[ -s "$CM_SETTINGS" ]] || echo '{}' >"$CM_SETTINGS"
  jq '. + {
    CLAUDE_MEM_EXCLUDED_PROJECTS: "/Users/Shared/**,/private/tmp/**",
    CLAUDE_MEM_PROJECT_NAME_SOURCE: "git-remote",
    CLAUDE_MEM_MEDIA_CAPTURE_ENABLED: "false",
    CLAUDE_MEM_AUTO_UPDATE: "false",
    CLAUDE_MEM_BACKUP_ENABLED: "true",
    CLAUDE_MEM_SKILLS_DISABLED: "2026,agent-cost-report,babysit,backup-setup,build,build-and-release,ccs-align,childhood,cloud-sync,codex-setup,design-is,do,gbrain,handoff,knowledge-agent,learn-codebase,make-plan,mode-creator,oh-my-issues,pathfinder,release,repo-index-trace,screenpipe,set-mode,smart-explore,top-of-mind,version-bump,what-the,wowerpoint"
  }' "$CM_SETTINGS" >"$CM_SETTINGS.new" && command mv -f "$CM_SETTINGS.new" "$CM_SETTINGS"
}
if [[ ! -d "$HOME/.claude/plugins/cache/thedotmack/claude-mem/${CM#*@}" ]] || ! command -v claude-mem >/dev/null; then
  try memory_settings
  try npx -y "$CM" install --ide claude-code --provider claude --model haiku --runtime worker --no-auto-start
  try npx -y "$CM" telemetry disable
fi
try memory_settings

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
