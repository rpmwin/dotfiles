#!/bin/bash
# Day-0 bootstrap — cross-platform, idempotent
# Usage: git clone <repo> ~/dotfiles && cd ~/dotfiles && ./install.sh
set -eo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
OS="$(uname)"
# Downloads that fail are listed at the end instead of stopping the run.
failed=()

echo "==> Dotfiles bootstrap ($OS)"

# ----------------------------------------------------------
# 1. Install Homebrew
# ----------------------------------------------------------
if ! command -v brew &>/dev/null; then
  if [[ "$OS" == "Linux" ]] && command -v apt-get &>/dev/null; then
    echo "==> Installing Homebrew's build tools with apt (needs sudo)..."
    sudo apt-get update && sudo apt-get install -y build-essential procps curl file git
  fi
  echo "==> Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  # Add brew to PATH for this session
  if [[ -f /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -f /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  else
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
  fi
else
  echo "==> Homebrew already installed"
fi

# ----------------------------------------------------------
# 2. Install packages
# ----------------------------------------------------------
echo "==> Installing packages from Brewfile..."
brew bundle --file="$DOTFILES/Brewfile" || failed+=("Brewfile")

# Optional: work/personal bundles
if [[ -f "$DOTFILES/Brewfile.work" ]]; then
  read -p "Install work packages? [y/N] " -n 1 -r
  echo
  [[ $REPLY =~ ^[Yy]$ ]] && { brew bundle --file="$DOTFILES/Brewfile.work" || failed+=("Brewfile.work"); }
fi

if [[ -f "$DOTFILES/Brewfile.personal" ]]; then
  read -p "Install personal packages? [y/N] " -n 1 -r
  echo
  [[ $REPLY =~ ^[Yy]$ ]] && { brew bundle --file="$DOTFILES/Brewfile.personal" || failed+=("Brewfile.personal"); }
fi

# ----------------------------------------------------------
# 3. Backup existing configs
# ----------------------------------------------------------
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d_%H%M%S)"
echo "==> Backing up existing configs to $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"

# Backup files that stow will replace
for f in .zshrc .zshenv .tmux.conf .gitconfig .gitignore_global; do
  [[ -f "$HOME/$f" && ! -L "$HOME/$f" ]] && cp "$HOME/$f" "$BACKUP_DIR/"
done
for d in .config/nvim .config/ghostty .config/bat .config/btop .config/lazygit .config/yazi .config/mise .config/atuin .ssh .poshthemes; do
  [[ -d "$HOME/$d" && ! -L "$HOME/$d" ]] && cp -R "$HOME/$d" "$BACKUP_DIR/"
done

# Claude Code writes a settings.json of its own; --adopt would pull it over ours.
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
if [[ -f "$CLAUDE_SETTINGS" && ! -L "$CLAUDE_SETTINGS" ]]; then
  mv "$CLAUDE_SETTINGS" "$BACKUP_DIR/claude-settings.json"
fi

# ----------------------------------------------------------
# 4. Stow all packages
# ----------------------------------------------------------
echo "==> Stowing dotfiles..."
# Real folders first: if they are missing, stow links the whole folder into
# this public repo, and keys or local.zsh written there later land in it.
mkdir -p "$HOME/.zsh" "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
"$DOTFILES/stow.sh" --adopt

# Review adopted changes
if [[ -n "$(git -C "$DOTFILES" diff)" ]]; then
  echo "==> stow --adopt pulled in changes. Review with: cd $DOTFILES && git diff"
fi

# ----------------------------------------------------------
# 5. macOS defaults
# ----------------------------------------------------------
if [[ "$OS" == "Darwin" && -f "$DOTFILES/macos.sh" ]]; then
  read -p "Apply macOS defaults? [y/N] " -n 1 -r
  echo
  [[ $REPLY =~ ^[Yy]$ ]] && bash "$DOTFILES/macos.sh"
fi

# The Nerd Font casks are macOS-only; without the font, prompt and ls icons show as boxes.
if [[ "$OS" == "Linux" ]] && ! fc-list 2>/dev/null | grep -q "JetBrainsMono Nerd"; then
  echo "==> Installing JetBrainsMono Nerd Font..."
  FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  mkdir -p "$FONT_DIR"
  { curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$FONT_DIR" && fc-cache -f >/dev/null; } \
    || echo "  (font download failed; run ./install.sh again)"
fi

# ----------------------------------------------------------
# 6. tmux plugin manager
# ----------------------------------------------------------
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [[ ! -d "$TPM_DIR" ]]; then
  echo "==> Installing TPM..."
  git clone https://github.com/tmux-plugins/tpm "$TPM_DIR" || failed+=("TPM")
else
  echo "==> TPM already installed"
fi

# ----------------------------------------------------------
# 7. Neovim plugins (headless)
# ----------------------------------------------------------
if command -v nvim &>/dev/null; then
  echo "==> Installing nvim plugins..."
  nvim --headless "+Lazy! sync" +qa 2>/dev/null || echo "  (plugins will install on next nvim open)"
fi

# ----------------------------------------------------------
# 8. Git hooks
# ----------------------------------------------------------
echo "==> Setting git hooks path..."
git -C "$DOTFILES" config core.hooksPath hooks/

# ----------------------------------------------------------
# 9. Machine-local override stubs (gitignored, never committed)
# ----------------------------------------------------------
[[ -f "$HOME/.zsh/local.zsh" ]] || printf '# Machine-local zsh: secrets, work aliases, extra PATH\n' > "$HOME/.zsh/local.zsh"
[[ -f "$HOME/.gitconfig.local" ]] || printf '# Machine-local git: work identity / includeIf\n' > "$HOME/.gitconfig.local"
[[ -f "$HOME/.ssh/config.local" ]] || { printf '# Machine-local ssh hosts\n' > "$HOME/.ssh/config.local"; chmod 600 "$HOME/.ssh/config.local"; }
mkdir -p "${PROJECTS:-$HOME/dev}"

# ----------------------------------------------------------
# 10. Non-brew tools (prompted)
# ----------------------------------------------------------
if [[ "$OS" == "Darwin" ]]; then
  read -p "Install bun / opencode / Herdr app via their installers? [y/N] " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    command -v bun &>/dev/null      || curl -fsSL https://bun.com/install | bash || failed+=("bun")
    command -v opencode &>/dev/null || curl -fsSL https://opencode.ai/install | bash || failed+=("opencode")
    [[ -d /Applications/Herdr.app || -d "$HOME/Applications/Herdr.app" ]] || curl -fsSL https://releases.herdr.dev/app/install.sh | sh || failed+=("Herdr")
  fi
fi
command -v mise &>/dev/null && { mise install -y || failed+=("mise install"); }

# ----------------------------------------------------------
# 11. Claude Code plugins and skills
# ----------------------------------------------------------
command -v claude &>/dev/null || curl -fsSL https://claude.ai/install.sh | bash || failed+=("Claude Code")
export PATH="$HOME/.local/bin:$PATH"
"$DOTFILES/scripts/ai-setup.sh" || echo "  (log in to claude, then run: dots ai)"

# ----------------------------------------------------------
# Done
# ----------------------------------------------------------
echo ""
if [[ ${#failed[@]} -gt 0 ]]; then
  echo "==> Done, but these failed: ${failed[*]}" >&2
  echo "    Run ./install.sh again; finished steps are skipped." >&2
else
  echo "==> Bootstrap complete!"
fi
echo "    Open a new terminal to load the config."
echo "    Machine-specific overrides: ~/.zsh/local.zsh"
[[ ${#failed[@]} -eq 0 ]]
