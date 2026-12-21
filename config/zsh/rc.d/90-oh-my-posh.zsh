eval "$(oh-my-posh init zsh --config "$OMP_CONFIG")"

set_poshcontext() {
  local dataos_dir="$HOME/.dataos/v2"
  local context_file="$dataos_dir/dataos.context.yaml"
  local context_id context_name tenancy_file tenancy_id tenancy host tenant
  local -A meta
  typeset -gA _dataos_prompt
  export DATAOS_TENANT='' DATAOS_INSTANCE='' DATAOS_INSTANCE_URL=''

  if zmodload -F zsh/stat b:zstat 2>/dev/null &&
     zstat -H meta -F '%s.%N' -- "$context_file" 2>/dev/null; then
    context_id="$meta[device]:$meta[inode]:$meta[mtime]:$meta[ctime]:$meta[size]"
  fi
  if [[ -n $context_id && $context_id == "${_dataos_prompt[context_id]-}" ]]; then
    context_name=$_dataos_prompt[name]
  else
    context_name="$(command yq -er '.contexts.current_context_name // ""' \
      "$context_file" 2>/dev/null)" || return 0
  fi

  tenancy_file="$dataos_dir/$context_name/.dataos.tenancy.config.yaml"
  if [[ -n $context_id ]] && zstat -H meta -F '%s.%N' -- "$tenancy_file" 2>/dev/null; then
    tenancy_id="$context_id:$meta[device]:$meta[inode]:$meta[mtime]:$meta[ctime]:$meta[size]"
  fi
  if [[ -n $tenancy_id && $tenancy_id == "${_dataos_prompt[tenancy_id]-}" ]]; then
    host=$_dataos_prompt[host]
    tenant=$_dataos_prompt[tenant]
  else
    tenancy="$(command yq -r '.tenancy | [.dataos_fqdn // "", .dataos_tenant // ""] | @tsv' \
      "$tenancy_file" 2>/dev/null)" || return 0
    IFS=$'\t' read -r host tenant <<< "$tenancy"
    _dataos_prompt=(context_id "$context_id" name "$context_name" tenancy_id "$tenancy_id" host "$host" tenant "$tenant")
  fi

  export DATAOS_TENANT="$tenant"
  export DATAOS_INSTANCE="${host%%.*}"
  export DATAOS_INSTANCE_URL="$host"
}
