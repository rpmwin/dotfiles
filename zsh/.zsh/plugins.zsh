# Oh-My-Posh prompt (plain mode uses a simple prompt, see `plain` in functions.zsh)
_omp="$(command -v oh-my-posh 2>/dev/null)"
if is_plain; then
  PROMPT='%F{blue}%~%f %# '
elif [[ -x "$_omp" ]]; then
  eval "$("$_omp" init zsh --config ~/.poshthemes/catppuccin_mocha.omp.json)"
fi
unset _omp

# fzf
if command -v fzf &>/dev/null; then
  eval "$(fzf --zsh)" 2>/dev/null || source <(fzf --zsh) 2>/dev/null
  export FZF_DEFAULT_COMMAND="fd --type f --hidden --follow --exclude .git"
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  export FZF_ALT_C_COMMAND="fd --type d --hidden --follow --exclude .git"
fi

# Zoxide (smart cd) — `cd` itself is zoxide-powered, like the old Mac
command -v zoxide &>/dev/null && eval "$(zoxide init zsh --cmd cd)" && alias z=cd zi=cdi

# Direnv
command -v direnv &>/dev/null && eval "$(direnv hook zsh)"

# Atuin (shell history)
command -v atuin &>/dev/null && eval "$(atuin init zsh --disable-up-arrow)"

# Mise (language version manager)
command -v mise &>/dev/null && eval "$(mise activate zsh)"

# Autosuggestions + syntax highlighting (via Homebrew)
if [[ -n "$BREW_PREFIX" ]]; then
  [[ -f "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
    source "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  [[ -f "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
    source "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi
