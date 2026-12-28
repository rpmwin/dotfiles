# Make directory and cd into it
mkcd() {
  mkdir -p "$1" && cd "$1"
}

# Kill process on a port
killport() {
  lsof -ti:$1 | xargs kill -9
}

# Extract almost any archive
extract() {
  if [ -f "$1" ]; then
    case "$1" in
      *.tar.bz2) tar xjf "$1" ;;
      *.tar.gz)  tar xzf "$1" ;;
      *.bz2)     bunzip2 "$1" ;;
      *.gz)      gunzip "$1" ;;
      *.tar)     tar xf "$1" ;;
      *.zip)     unzip "$1" ;;
      *.7z)      7z x "$1" ;;
      *) echo "Cannot extract '$1'" ;;
    esac
  else
    echo "'$1' is not valid"
  fi
}

# Temp directory for quick experiments — tt [name]
# tt → /tmp/tt, tt foo → /tmp/tt-foo
tt() {
  local name="${1:-}"
  local dir="/tmp/tt${name:+-$name}"
  rm -rf "$dir"
  mkdir -p "$dir"
  cd "$dir"
  git init -q
  cat > CLAUDE.md << 'EOF'
# Throwaway Session

No project context. No rules. Blank slate.
Exploratory only — no assumptions about stack or conventions.
EOF
  git add -A && git commit -q -m "init throwaway session"
  echo "→ $dir"
}

# List active tt sessions
ttls() {
  ls -d /tmp/tt* 2>/dev/null || echo "no tt sessions"
}

# Clean all tt sessions
ttc() {
  rm -rf /tmp/tt* && echo "cleaned"
}

# Git shorthand — g s, g a, g c "msg", g save "msg"
g() {
  case "$1" in
    s)    git status ;;
    a)    git add . ;;
    c)    git commit -m "$2" ;;
    p)    git push ;;
    l)    git log --oneline --graph --decorate ;;
    up)   git pull ;;
    b)    git branch ;;
    save) git add . && git commit -m "$2" && git push ;;
    *)    git "$@" ;;
  esac
}

# Plain mode: no icons, simple prompt. For phones and terminals without a Nerd Font.
# On when ~/.zsh/plain exists, PLAIN_TERM=1, or the shell is an SSH session.
is_plain() { [[ "$PLAIN_TERM" == 1 || -f ~/.zsh/plain || -n "$SSH_CONNECTION" ]]; }
eza_ls() {
  if is_plain; then command eza "$@"; else command eza --icons=auto "$@"; fi
}
plain() { touch ~/.zsh/plain && exec zsh; }
fancy() { rm -f ~/.zsh/plain; unset PLAIN_TERM; exec zsh; }

# Claude Code. A macOS SSH shell cannot read the Keychain login, so there it runs
# in Herdr's core, which starts from the desktop login. ctrl+\ detaches, `hc` returns.
function cc {  # not cc(): an old cc alias would expand here
  if [[ "$OSTYPE" == darwin* && -n "$SSH_CONNECTION" && -z "$HC_TERMINAL_ID" && -t 0 && -t 1 ]] && (( $+commands[hc] )); then
    local name="cc-$(date +%H%M%S)"
    # Full path: hc's own PATH can find a different claude than this shell.
    hc run --bg --name "$name" -- "$commands[claude]" "$@" >/dev/null && hc attach "$name"
  else
    claude "$@"
  fi
}

# Dotfiles manager
dots() {
  case "$1" in
    update) cd "$DOTFILES" && git pull && brew bundle --file="$DOTFILES/Brewfile" && "$DOTFILES/stow.sh" && "$DOTFILES/scripts/ai-setup.sh" ;;
    ai)     "$DOTFILES/scripts/ai-setup.sh" ;;
    edit)   $EDITOR "$DOTFILES" ;;
    cd)     cd "$DOTFILES" ;;
    check)  "$DOTFILES/scripts/symlink-check.sh" ;;
    add)
      (( $# >= 3 )) || { echo 'Usage: dots add "type(scope): summary" <path>...'; return 1; }
      local msg="$2"; shift 2
      cd "$DOTFILES" || return
      local br="$(git branch --show-current)"
      case "$br" in
        main)   git switch -c "dots/$(date +%Y%m%d-%H%M%S)" || return ;;
        dots/*) ;;
        *)      echo "dots add: on '$br'; switch to main or a dots/ branch first"; return 1 ;;
      esac
      git add -- "$@" && git commit -m "$msg" -- "$@" && git push -u origin HEAD ;;
    status) cd "$DOTFILES" && git status ;;
    skills) shift; "$DOTFILES/scripts/skills-list.sh" "$@" ;;
    *)      echo "Usage: dots {update|ai|edit|cd|check|add|status|skills}" ;;
  esac
}
