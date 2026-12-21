local tools = require 'dotfiles.tools'

return {
  {
    'mason-org/mason.nvim',
    lazy = false,
    ---@module 'mason.settings'
    ---@type MasonSettings
    ---@diagnostic disable-next-line: missing-fields
    opts = {},
  },

  {
    'WhoIsSethDaniel/mason-tool-installer.nvim',
    dependencies = { 'mason-org/mason-lspconfig.nvim' },
    init = function()
      -- Check once without replaying FileType or repeating an explicit install.
      vim.api.nvim_create_autocmd('FileType', {
        pattern = vim.list_extend({ 'json', 'css', 'scss', 'html', 'markdown' }, tools.lsp_filetypes),
        once = true,
        callback = vim.schedule_wrap(function()
          if not package.loaded['mason-tool-installer'] then vim.cmd.MasonToolsInstall() end
        end),
      })
    end,
    cmd = {
      'MasonToolsClean',
      'MasonToolsInstall',
      'MasonToolsInstallSync',
      'MasonToolsUpdate',
      'MasonToolsUpdateSync',
    },
    opts = {
      run_on_start = false,
      ensure_installed = vim.list_extend(vim.list_slice(tools.servers), tools.formatters),
      integrations = { ['mason-nvim-dap'] = false },
    },
  },
}
