export NVM_DIR="$HOME/.nvm"

__dotfiles_prepare_node() {
  emulate -L zsh
  local root version dir
  if [[ -n ${NVM_BIN:-} && -x "$NVM_BIN/node" ]]; then
    root=${NVM_BIN:h}
  else
    # Leave alias chains, version filters and npm prefix checks to nvm.
    [[ -r "$NVM_DIR/alias/default" && ! -f "$HOME/.npmrc" ]] || return 1
    [[ -z $NVM_ONLY && -z $PREFIX && $NVM_SYMLINK_CURRENT != true ]] || return 1
    [[ -z $NPM_CONFIG_PREFIX && -z $npm_config_prefix ]] || return 1
    [[ :$PATH: != *":$NVM_DIR/versions/"* ]] || return 1
    version=$(<"$NVM_DIR/alias/default")
    [[ ! -e "$NVM_DIR/alias/$version" ]] || return 1
    version=${version#v}
    [[ $version == (<->|<->.<->|<->.<->.<->) ]] || return 1

    # Match whole version components, newest first (24.10 before 24.9).
    for dir in "$NVM_DIR"/versions/node/v<->.<->.<->(N/nOn); do
      [[ ${dir:t}. == "v$version."* ]] || continue
      root=$dir
      break
    done
    [[ -n $root && -x "$root/bin/node" && ! -f "$root/etc/npmrc" &&
       ! -f "$root/lib/node_modules/npm/npmrc" ]] || return 1

    dir=$PWD
    while [[ -n $dir && $dir != / && ! -f "$dir/package.json" && ! -d "$dir/node_modules" ]]; do
      dir=${dir:h}
    done
    [[ ! -f "$dir/.npmrc" ]] || return 1
  fi

  export NVM_BIN="$root/bin" NVM_INC="$root/include/node"
  path=("$NVM_BIN" "${path[@]}")
  if [[ ":${MANPATH:-}:" != *":$root/share/man:"* ]]; then
    export MANPATH="$root/share/man:${MANPATH:-}"
    [[ :$MANPATH: == *::* ]] || MANPATH+=:
  fi
  return 0
}

if __dotfiles_prepare_node; then
  # Completion calls nvm_ls in a subshell before the first nvm command.
  nvm nvm_ls() {
    emulate -L zsh
    local invoked=${funcstack[1]}
    unfunction nvm nvm_ls
    source "$BREW_PREFIX/opt/nvm/nvm.sh" --no-use || return $?
    "$invoked" "$@"
  }
else
  source "$BREW_PREFIX/opt/nvm/nvm.sh"
fi
unfunction __dotfiles_prepare_node
source "$BREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"

if [[ -f "$HOME/.local/bin/env" ]]; then
  . "$HOME/.local/bin/env"
fi
