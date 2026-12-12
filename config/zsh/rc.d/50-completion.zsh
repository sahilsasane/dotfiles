autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^x^e' edit-command-line

fpath=("$HOME/.docker/completions" $fpath)

for _dotfiles_keymap in emacs viins vicmd; do
  [[ -n "${terminfo[khome]:-}" ]] && bindkey -M "$_dotfiles_keymap" "${terminfo[khome]}" beginning-of-line
  [[ -n "${terminfo[kend]:-}" ]] && bindkey -M "$_dotfiles_keymap" "${terminfo[kend]}" end-of-line
done
unset _dotfiles_keymap
