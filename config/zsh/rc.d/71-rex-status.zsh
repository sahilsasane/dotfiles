[[ "${TERM_PROGRAM:-}" == rex ]] || return 0

zmodload zsh/datetime
autoload -Uz add-zsh-hook

typeset -gi REX_STATUS_MIN_SECONDS=${REX_STATUS_MIN_SECONDS:-10}
typeset -ga REX_STATUS_IGNORE=(nvim vim vi ssh claude codex less man lazygit yazi htop btop top tmux fzf)

_rex_status_report() {
  printf '\e]7501;state=%s:msg=%s\e\\' "$1" "$(print -rn -- "$2" | base64 | tr -d '\n')"
}

_rex_status_preexec() {
  typeset -g _rex_status_cmd=$1 _rex_status_start=$EPOCHSECONDS
}

_rex_status_precmd() {
  local code=$? cmd=${_rex_status_cmd:-} start=${_rex_status_start:-}
  unset _rex_status_cmd _rex_status_start
  [[ -n $start ]] || return 0
  (( code != 0 && code != 130 && code != 148 )) || return 0
  (( EPOCHSECONDS - start >= REX_STATUS_MIN_SECONDS )) || return 0
  local -a words=(${(z)cmd})
  (( ${REX_STATUS_IGNORE[(Ie)${words[1]}]} )) && return 0

  _rex_status_report error "exit $code: ${cmd[1,80]}"
}

add-zsh-hook preexec _rex_status_preexec
precmd_functions=(_rex_status_precmd ${precmd_functions:#_rex_status_precmd})

typeset -g _BGRUN_SCRIPT='
_rex_status_report working "$1"
( eval "$1" )
code=$?
case $code in
  0) _rex_status_report done "$1" ;;
  130|148) _rex_status_report idle "$1" ;;
  *) _rex_status_report error "exit $code: $1" ;;
esac
exit $code
'

bgrun() {
  (( $# )) || { print -u2 'usage: bgrun COMMAND...'; return 2 }
  local cmd
  (( $# == 1 )) && cmd=$1 || cmd=${(j: :)${(q)@}}
  rex run --split=below --keep-open --focus=false --ratio 30 --cwd "$PWD" --label "${cmd[1,40]}" \
    --shell=none -- zsh -ic "$_BGRUN_SCRIPT" bgrun "$cmd" >/dev/null
}
