export CLICOLOR=1
unset NO_COLOR
export EDITOR="nvim"
export VISUAL="$EDITOR"
export FCEDIT="$EDITOR"
unset LSCOLORS
export CLAUDE_CODE_NO_FLICKER=1
if [[ "${TERM_PROGRAM:-}" == rex ]]; then
  unset CLAUDE_CODE_DISABLE_TERMINAL_TITLE
else
  export CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1
fi
export HOMEBREW_NO_ENV_HINTS=1
export MANPAGER='col -b | bat --style=plain --language=man --color=always'

() {
  emulate -L zsh
  unsetopt xtrace
  local service fd
  local -A pipes

  for service in openai_api_key hf_token wiz_client_id wiz_client_secret \
                 openrouter_api_key runpod_vllm_key runpod_api_key; do
    if exec {fd}< <(/usr/bin/security find-generic-password -a "$USER" -s "$service" -w 2>/dev/null); then
      pipes[$service]=$fd
    else
      typeset -gx "${(U)service}="
    fi
  done

  for service fd in "${(@kv)pipes}"; do
    typeset -gx "${(U)service}=$(</dev/fd/$fd)"
    exec {fd}<&-
  done
}

export OPENAI_MODEL="${OPENAI_MODEL:-gpt-6-luna}"
export TER_MODEL_ID="BAAI/bge-small-en-v1.5"
export GRANTEE_ID="sahilsasanetmdcio"

bindkey -v
KEYTIMEOUT=1

bindkey -M viins '^[^M' self-insert-unmeta
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' backward-kill-line
bindkey -M viins '^B' backward-char
bindkey -M viins '^F' forward-char
bindkey -M viins '^[b' backward-word
bindkey -M viins '^[f' forward-word
bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^P' up-line-or-history
bindkey -M viins '^N' down-line-or-history

vi-yank-to-clipboard() {
  zle vi-yank
  print -rn -- "$CUTBUFFER" | pbcopy
}
zle -N vi-yank-to-clipboard
bindkey -M visual 'y' vi-yank-to-clipboard

HISTFILE="$HOME/.zsh_history"
HISTSIZE=1000000
SAVEHIST=1000000
