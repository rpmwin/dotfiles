# dotfiles

Personal dotfiles for rpmwin, managed with GNU Stow. The source of truth for every machine: a config change made on a machine lands here through a branch and a PR.

## Commands

- New machine: `git clone https://github.com/rpmwin/dotfiles.git ~/dotfiles && cd ~/dotfiles && ./install.sh` (brew, Brewfiles, backup, stow, macOS defaults).
- Re-stow, safe to re-run: `./stow.sh`. First run over existing files: `./stow.sh --adopt`, then `git diff` to review what it pulled in.
- `dots update`: git pull, brew bundle, re-stow.
- `dots check`: check that symlinks point into `~/dotfiles`.
- `dots add "type(scope): msg" <path>...`: commit the named paths and push, from `main` (makes a `dots/` branch) or a `dots/` branch only.
- `dots skills`: list every Claude skill (global, project, archived). Also `dots status`, `dots edit`, `dots cd`.
- Check a shell change: `zsh -i -c exit` and `shellcheck <file>`.

## Layout

Every top-level dir except `bin/ scripts/ hooks/ docs/ .github/` is a stow package linked into `$HOME`:
- `zsh/`: `~/.zshrc`, `~/.zshenv`, `~/.zlogin`, `~/.zsh/*.zsh`
- `git/`: `~/.gitconfig`, `~/.gitconfig-personal`, `~/.gitignore_global`
- `ghostty/ bat/ btop/ lazygit/ yazi/ atuin/ mise/ nvim/ homebrew/`: `~/.config/<tool>/`
- `tmux/`: `~/.tmux.conf` (plugins via TPM)
- `herdr-app/`: `~/.config/herdr-app/settings.json`, linked file by file
- `posh/`: `~/.poshthemes/`
- `ssh/`: `~/.ssh/config` only
- `claude/`: `~/.claude/CLAUDE.md`, `settings.json`, `rules/`, `skills/<name>/`, `hooks/`, linked file by file. Run `./stow.sh` after adding a file.
- Claude Code writes to `~/.claude/settings.json`, so its changes show up in `git diff` here. Review them before a commit.

`bin/` holds scripts run by path, not stowed:
- `state_lint.py`: checks the workspace state files (`--all --root ~/dev/notebook`, `--self-test`)
- `tokens.sh [days]`: token use by model and the largest chats
- `improve-gate.sh [--run [--force]]`: weekly improvement run (never pushes dotfiles itself); the prompt is `RUN-improve.md` in notebook, the launchd plist is in `scripts/launchd/`

Brewfiles: `Brewfile` (every machine), `Brewfile.personal` (GUI apps, VS Code extensions), `Brewfile.work` (work-only tools). Lines are `brew "x"`, `cask "x"`, `tap "x"` or `vscode "x"`.

zsh: `.zshrc` sources `.zshenv`, then `.zsh/exports.zsh`, `completions.zsh`, `aliases.zsh`, `functions.zsh`, `plugins.zsh` (syntax highlighting last), `macos.zsh` or `linux.zsh`, then gitignored `~/.zsh/local.zsh`.

Machine-local files, gitignored:
- `~/.zsh/local.zsh`: secrets, API keys, work aliases, machine-only PATH
- `~/.gitconfig.local`: work identity and `includeIf` for work dirs
- `~/.ssh/config.local`: private hosts
- `~/.claude/rules/local-*.md`: client and employer rules for Claude

Safety checks: the pre-commit hook (`core.hooksPath hooks/`, set by `install.sh`) runs `shellcheck` on staged shell scripts and `gitleaks protect --staged`. CI (macOS and Ubuntu) runs `stow --simulate` for each package and `shellcheck`.

## Rules

- This repo is PUBLIC. MUST NOT commit secrets, keys, tokens, client or employer names, work details, hostnames or IPs. They go in the machine-local files above.
- MUST NOT write `brew install "x"` in a Brewfile.
- A new alias MUST go in `aliases.zsh`, a new function in `functions.zsh`, OS-specific code in the platform file. MUST check that the name is not taken first.
- MUST edit files in the repo or through their `~` symlink. MUST NOT replace a symlink with a copy.
- SHOULD write POSIX-style shell unless a zsh feature is intended.
- MUST test a shell change with `zsh -i -c exit` before calling it done.
- MUST run `claude/.claude/hooks/test_hooks.sh` before a hook change is merged.
- User-level rule files: `paths:` globs match relative to the session's working directory, so a `~/...` pattern never matches. MUST NOT use `~` in a rule's `paths`.
- `claude/.claude/hooks/herdr-agent-state.sh` is managed by Herdr. MUST NOT edit it.
