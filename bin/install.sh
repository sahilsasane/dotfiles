#!/usr/bin/env bash
set -euo pipefail

DOTFILES_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_HOME="$HOME/.config"
DATA_HOME="$HOME/.local/share"

backup_path() {
  local target="$1"
  if [[ -e "$target" && ! -L "$target" ]]; then
    local backup_dir="${2:-$(dirname "$target")}"
    local backup="$backup_dir/${target##*/}.backup.$(date +%Y%m%d%H%M%S)"
    mkdir -p "$backup_dir"
    mv "$target" "$backup"
    echo "Backed up $target -> $backup"
  fi
}

link_path() {
  local source="$1"
  local target="$2"
  mkdir -p "$(dirname "$target")"
  backup_path "$target" "${3:-}"
  ln -sfn "$source" "$target"
}

prepare_runtime_dir() {
  local target="$1"
  if [[ -L "$target" ]]; then
    rm "$target"
  elif [[ -e "$target" && ! -d "$target" ]]; then
    backup_path "$target"
  fi
  mkdir -p "$target"
}

clone_or_update() {
  local repo="$1"
  local target="$2"
  if [[ -d "$target/.git" ]]; then
    git -C "$target" pull --ff-only
  else
    mkdir -p "$(dirname "$target")"
    git clone --depth=1 "$repo" "$target"
  fi
}

clone_or_update https://github.com/ohmyzsh/ohmyzsh.git \
  "$DATA_HOME/oh-my-zsh"

clone_or_update https://github.com/tmux-plugins/tpm \
  "$DATA_HOME/tmux/plugins/tpm"
clone_or_update https://github.com/catppuccin/tmux \
  "$DATA_HOME/tmux/plugins/catppuccin"
clone_or_update https://github.com/tmux-plugins/tmux-cpu \
  "$DATA_HOME/tmux/plugins/tmux-cpu"
clone_or_update https://github.com/tmux-plugins/tmux-battery \
  "$DATA_HOME/tmux/plugins/tmux-battery"
clone_or_update https://github.com/laktak/extrakto \
  "$DATA_HOME/extrakto"

# .zshenv is the only file zsh reads from $HOME; it points ZDOTDIR at ~/.config/zsh.
link_path "$DOTFILES_ROOT/home/.zshenv" "$HOME/.zshenv"

link_path "$DOTFILES_ROOT/bin/lgai" "$HOME/.local/bin/lgai"
link_path "$DOTFILES_ROOT/bin/lg-nvim-edit" "$HOME/.local/bin/lg-nvim-edit"
link_path "$DOTFILES_ROOT/bin/tmx" "$HOME/.local/bin/tmx"
link_path "$DOTFILES_ROOT/bin/ds" "$HOME/.local/bin/ds"

# Keep backups outside the directories clients scan for skills.
for client in .claude .codex; do
  for skill in decision report-writing spawn; do
    link_path "$DOTFILES_ROOT/skills/$skill" "$HOME/$client/skills/$skill" \
      "$HOME/$client/skill-backups"
  done
done

# Each config/<tool> becomes ~/.config/<tool>, except the tools below that need
# a real directory.
for source in "$DOTFILES_ROOT"/config/*; do
  case "${source##*/}" in atuin|git|kitty|lazygit) continue ;; esac
  link_path "$source" "$CONFIG_HOME/${source##*/}"
done

prepare_runtime_dir "$CONFIG_HOME/lazygit"
link_path "$DOTFILES_ROOT/config/lazygit/config.yml" "$CONFIG_HOME/lazygit/config.yml"

prepare_runtime_dir "$CONFIG_HOME/atuin"
link_path "$DOTFILES_ROOT/config/atuin/config.toml" "$CONFIG_HOME/atuin/config.toml"
link_path "$DOTFILES_ROOT/config/atuin/themes" "$CONFIG_HOME/atuin/themes"

prepare_runtime_dir "$CONFIG_HOME/git"
link_path "$DOTFILES_ROOT/config/git/config" "$CONFIG_HOME/git/config"
link_path "$DOTFILES_ROOT/config/git/ignore" "$CONFIG_HOME/git/ignore"
link_path "$DOTFILES_ROOT/config/git/gitk" "$CONFIG_HOME/git/gitk"

prepare_runtime_dir "$CONFIG_HOME/kitty"
link_path "$DOTFILES_ROOT/config/kitty/kitty.conf" "$CONFIG_HOME/kitty/kitty.conf"
link_path "$DOTFILES_ROOT/config/kitty/themes" "$CONFIG_HOME/kitty/themes"

mkdir -p "$HOME/.cache"

if [[ "$(uname)" = Darwin ]]; then
  mkdir -p "$HOME/Library/LaunchAgents"
  for plist in "$DOTFILES_ROOT"/macos/launchd/*.plist; do
    label="$(basename "$plist" .plist)"
    launch_agent="$HOME/Library/LaunchAgents/$label.plist"
    sed "s#__HOME__#$HOME#g" "$plist" > "$launch_agent"
    launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$launch_agent"
  done
fi

echo "Linked dotfiles into $HOME."
