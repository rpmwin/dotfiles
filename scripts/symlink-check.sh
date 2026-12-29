#!/bin/bash
# Verify all stow symlinks are healthy
# Usage: ./scripts/symlink-check.sh

# shellcheck source=/dev/null
source "$(dirname "$0")/utils.sh"

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
errors=0
count=0

print_step "Checking symlinks..."

# Every tracked file in a stow package must resolve from $HOME to the repo copy.
# -ef holds whether stow linked the file itself or a folder above it.
while IFS= read -r file; do
  [[ "$file" == tailscale/* && "$(uname)" != "Darwin" ]] && continue
  case "$file" in
    bin/*|scripts/*|hooks/*|docs/*|.github/*|.claude/*) continue ;;
    */*) ;;
    *) continue ;;
  esac
  target="$HOME/${file#*/}"
  count=$((count + 1))
  if [[ ! "$target" -ef "$DOTFILES/$file" ]]; then
    print_warn "$target is not linked to $file"
    errors=$((errors + 1))
  elif [[ "$file" == claude/* || "$file" == herdr-app/* ]] && [[ ! -L "$target" ]]; then
    print_warn "$target is reached through a linked folder. Unstow it, then run ./stow.sh."
    errors=$((errors + 1))
  fi
done < <(git -C "$DOTFILES" ls-files)

echo ""
if [[ $count -eq 0 ]]; then
  print_err "No files found in $DOTFILES."
  exit 1
elif [[ $errors -gt 0 ]]; then
  print_err "$errors of $count files not linked. Run ./stow.sh to fix."
  exit 1
fi
print_ok "All $count files linked."
