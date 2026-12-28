# Dotfiles

[![Install](https://github.com/Ran350/chezmoi-dotfies/actions/workflows/install.yml/badge.svg)](https://github.com/Ran350/chezmoi-dotfies/actions/workflows/install.yml)

My dotfiles managed by [chezmoi](https://www.chezmoi.io/).

## 🚀 Installation

Verified in CI on macOS and Ubuntu.

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin" init --apply https://github.com/Ran350/chezmoi-dotfies.git
```

- You will be asked for your GitHub username and email address.
- `-b "$HOME/.local/bin"` keeps `chezmoi` on `PATH` (added by this zsh config). Start a new `zsh` after the install.

## 🛠️ Usage

```bash
# Pull the latest changes and apply them
chezmoi update

# Edit a managed file, preview, then apply
chezmoi edit <file>
chezmoi diff
chezmoi apply

# Start managing a file
chezmoi add ~/.config/some/file
```

### Contributing changes

`main` requires a pull request and passing CI.

```bash
chezmoi cd
git switch -c my-change
git commit -am "..." && git push -u origin my-change
gh pr create
# after merge
git switch main && chezmoi update
```

### mise tools

Versions are pinned in `mise.lock` (and `locks/` for npm tools).

```bash
mise upgrade
chezmoi add ~/.config/mise/mise.lock ~/.config/mise/locks
```

### Agent skills

[rulesync](https://github.com/dyoshikawa/rulesync) generates skills for Claude and Codex.
Add them under `home/dot_config/rulesync/dot_rulesync/skills/<name>/SKILL.md`, not directly in `~/.claude/skills`.

## 🖥️ Local Configuration

For machine-specific settings, create `~/.config/zsh/local.zsh`:

```bash
cp ~/.config/zsh/local.zsh.example ~/.config/zsh/local.zsh
```

This file is not managed by chezmoi (and is in the global gitignore). It can contain:

- Proxy settings
- Machine-specific aliases
- Work-related configurations
