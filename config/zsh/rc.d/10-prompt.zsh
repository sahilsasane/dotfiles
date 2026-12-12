typeset -g ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
export TLRC_CONFIG="${DOTFILES_ZSH_DIR}/../tldr/config-mocha.toml"
typeset -g DOTFILES_FZF_THEME_OPTS="$(<"${DOTFILES_ZSH_DIR}/fzf/dark.opts")"
typeset -g OMP_CONFIG="${DOTFILES_ZSH_DIR}/oh-my-posh/theme.omp.yaml"
export EZA_CONFIG_DIR="${DOTFILES_ZSH_DIR}/../eza"
export BAT_THEME="Catppuccin Mocha"
export LS_COLORS="$(vivid generate catppuccin-mocha)"
export RIPGREP_CONFIG_PATH="${RIPGREP_CONFIG_PATH:-${DOTFILES_ZSH_DIR}/../ripgrep/ripgrep.conf}"
typeset -gA ZSH_HIGHLIGHT_STYLES=(
  command 'fg=#89b4fa,bold'
  builtin 'fg=#cba6f7,bold'
  alias 'fg=#cba6f7,bold'
  arg0 'fg=#89b4fa,bold'
  path 'fg=#94e2d5'
  unknown-token 'fg=#f38ba8'
)
export LG_CONFIG_FILE="${DOTFILES_ZSH_DIR}/../lazygit/config.yml"
