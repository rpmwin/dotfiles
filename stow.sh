#!/bin/bash
# Stow all packages — auto-detects, cross-platform, idempotent

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
cd "$DOTFILES" || exit 1

# First run: --adopt moves real files into repo + creates symlinks
# After first run: normal stow (no --adopt)
ADOPT=""
[[ "$1" == "--adopt" ]] && ADOPT="--adopt"

# Auto-detect: any dir with dotfiles (not bin/scripts/hooks/docs/.github)
skip=(bin scripts hooks docs .github .git .claude)
# tailscale/ wraps the Mac app; on Linux it would hide the real tailscale.
[[ "$(uname)" == "Darwin" ]] || skip+=(tailscale)

failed=()

for dir in */; do
  pkg="${dir%/}"

  # Skip non-stow dirs
  [[ " ${skip[*]} " == *" ${pkg} "* ]] && continue

  # claude/, herdr-app/, tailscale/: link each file, never a whole folder.
  # Otherwise app state, skills, hooks and other tools' binaries written next
  # to them land in this public repo.
  fold=""
  [[ "$pkg" == "claude" || "$pkg" == "herdr-app" || "$pkg" == "tailscale" ]] && fold="--no-folding"

  echo "Stowing $pkg..."
  stow -v $ADOPT $fold --target="$HOME" "$pkg" || failed+=("$pkg")
done

if [[ ${#failed[@]} -gt 0 ]]; then
  echo "Failed to stow: ${failed[*]}" >&2
  exit 1
fi

echo "All packages stowed."
