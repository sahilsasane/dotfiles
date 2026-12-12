alias d='docker'
alias dv='docker volume'
alias dn='docker network'
alias dco='docker compose'
alias python='python3'
alias size='du -sh -- *(DN) 2>/dev/null | sort -rh'
alias c='clear'
alias h='history'
alias j='jobs -l'
alias path='echo $PATH | tr ":" "\n"'
alias rl='exec zsh -l'
alias mkdir='mkdir -pv'
alias ports='lsof -i -P -n | grep LISTEN'
alias cd='z'
alias lg='lazygit'
alias lzd='lazydocker'
alias tk='tmux kill-session -t'
alias t='tmux attach -t'
alias k='kubectl'
alias f='fzf --preview="bat --color=always {}"'
alias vim='nvim'
alias gal='git add --all'
alias ff='fastfetch --config "$DOTFILES_ZSH_DIR/../fastfetch/config.jsonc"'
alias bcat='bat --style=plain'
alias watch='watch '
alias rex='/Users/sahilsasane/Library/Application\ Support/com.superlogical.rex/RexServer/Versions/Current/Rex\ Server.app/Contents/MacOS/rex'
alias mdv='md-viewer'
alias mdo='md-viewer open '
alias rg='rg --color=always'
alias fd='fd --color=always'
alias bat='bat --color=always'
alias eza='eza --color=always'
alias jq='jq -C'
alias yq='yq -C'

alias -s md='bat'
alias -s yaml='bat'
alias -s yml='bat'
alias -s py='nvim'
alias -s json='jless'
alias -s txt='bat --color=always'

alias -g NE='2>/dev/null'
alias -g DN='> /dev/null'
alias -g NUL='>/dev/null 2>&1'
alias -g C='| pbcopy'
alias -g JQ='| jq'
alias -g JL='| jless'
alias -g YJ='| yq -p=json'
alias -g YQ='| yqg'
alias -g F='| fzf'
alias -g R='| rg --color=always'
alias -g L='| less -R'
alias -g HD='| head'
alias -g T='| tail'
alias -g DS='| dsbox'
alias -g H='--help | bat --style=plain --language=help --color=always'
alias -g HP='help | bat --style=plain --language=help --color=always'
alias -g V='--version'

__dotfiles_doc_command() {
  local name="$1" alias_value
  local -a alias_words

  alias_value="${aliases[$name]-}"
  if [[ -z "$alias_value" ]]; then
    print -r -- "$name"
    return 0
  fi

  alias_words=("${(z)alias_value}")
  if (( ${#alias_words[@]} == 0 )) || [[ "${alias_words[1]}" == -* ]]; then
    print -r -- "$name"
    return 0
  fi

  print -r -- "${alias_words[1]}"
}

tldr() {
  local -a args=("$@")
  if (( $# > 0 )) && [[ "$1" != -* ]]; then
    args[1]="$(__dotfiles_doc_command "$1")"
  fi
  command tldr "${args[@]}"
}

yqg() {
  sed $'s/\x1b\\[[0-9;]*[A-Za-z]//g' \
    | yq -C "${@:-.}" \
    | perl -CS -pe 's/^((?:\e\[[0-9;]*m| )+)/my($p,$c,$o)=($1,"",""); while($p=~m{\G(\e\[[0-9;]*m|  | )}gc){my $t=$1; if($t=~m{^\e}){$c=$t;$o.=$t}elsif($t eq "  "){$o.="\e[38;2;45;45;45m\x{2502}\e[0m$c "}else{$o.=$t}} $o/e'
}

man() {
  local -a args=("$@")
  if (( $# > 0 )) && [[ "$1" != -* ]]; then
    args[1]="$(__dotfiles_doc_command "$1")"
  fi
  MANPAGER="${MANPAGER:-bat --style=plain --language=man}" command man "${args[@]}"
}
