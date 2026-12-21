local servers = {
  docker_language_server = { 'dockerfile', 'yaml.docker-compose', 'hcl.docker-bake' },
  gopls = { 'go', 'gomod', 'gowork', 'gotmpl' },
  ty = { 'python' },
  ts_ls = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
  eslint = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'vue', 'svelte', 'astro', 'htmlangular' },
  taplo = { 'toml' },
  rust_analyzer = { 'rust' },
  lua_ls = { 'lua' },
}

local filetypes = {}
for _, types in pairs(servers) do
  for _, ft in ipairs(types) do
    filetypes[ft] = true
  end
end

return {
  servers = vim.tbl_keys(servers),
  lsp_filetypes = vim.tbl_keys(filetypes),
  formatters = { 'ruff', 'stylua', 'prettierd', 'goimports' },
}
