vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.g.have_nerd_font = true
vim.g.enable_spider_motions = true
vim.g.enable_git_conflict = true

local rex_resume_token = vim.env.OSC7577_TOKEN
if rex_resume_token then
  vim.env.OSC7577_TOKEN = nil
  vim.api.nvim_create_autocmd({ 'SessionWritePost', 'SessionLoadPost' }, {
    desc = 'Report the current session to Rex',
    callback = function()
      local session = vim.v.this_session
      if session == '' then return end

      local argv = vim.tbl_map(vim.base64.encode, { 'nvim', '-S', session })
      -- The terminal owns the TUI process, which is the parent of this process.
      local body = ('pid=%d:time=%d:argv=%s'):format(vim.uv.os_getppid(), os.time(), table.concat(argv, ','))
      local mac = vim.fn.sha256(body .. ':' .. rex_resume_token)
      io.stderr:write('\27]7577;', body, ':mac=', mac, '\27\\')
    end,
  })
end

-- Allow trusted project-local .nvim.lua files to set project preferences.
vim.o.exrc = true

require 'options'
require 'keymaps'
require 'dotfiles.markdown_preview'

-- [[ Install `lazy.nvim` plugin manager ]]
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then error('Error cloning lazy.nvim:\n' .. out) end
end

---@type vim.Option
local rtp = vim.opt.rtp
rtp:prepend(lazypath)

require('lazy').setup({ { import = 'plugins' } }, { ---@diagnostic disable-line: missing-fields
  rocks = { enabled = false }, -- no plugin needs luarocks
  ui = {
    icons = vim.g.have_nerd_font and {} or {
      cmd = '⌘',
      config = '🛠',
      event = '📅',
      ft = '📂',
      init = '⚙',
      keys = '🗝',
      plugin = '🔌',
      runtime = '💻',
      require = '🌙',
      source = '📄',
      start = '🚀',
      task = '📌',
      lazy = '💤 ',
    },
  },
})

-- vim: ts=2 sts=2 sw=2 et
