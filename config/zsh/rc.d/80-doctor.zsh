dotfiles-doctor() {
  local item failed=0
  local -a commands_needed=(eza bat fd fzf rg zoxide atuin oh-my-posh vivid yq jq delta nvim lazygit tmux jless)
  local -a paths_needed=(
    "$ZSH/oh-my-zsh.sh"
    "$BREW_PREFIX/opt/nvm/nvm.sh"
    "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    "$HOME/.dataos/v2/bin/dataos-ctl"
  )

  for item in $commands_needed; do
    (( $+commands[$item] )) || { print -u2 "missing command: $item"; failed=1 }
  done
  for item in $paths_needed; do
    [[ -e $item ]] || { print -u2 "missing file: $item"; failed=1 }
  done

  (( failed )) || print "dotfiles-doctor: all good"
  return failed
}
