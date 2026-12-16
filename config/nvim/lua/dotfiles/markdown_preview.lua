local anchor = vim.env.REX_BLOCK
if not anchor or anchor == '' or vim.env.MD_VIEWER_PLUGIN then return end

local rex = vim.fn.exepath 'rex'
if rex == '' then rex = vim.fn.exepath '/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex' end
local viewer = vim.fn.exepath 'md-viewer'
local markdown = { md = true, markdown = true, mkd = true, mkdn = true, mdwn = true, mdown = true }
local previews = {}
local pending = 0
local exiting = false

local function run(args, callback)
  pending = pending + 1
  local function finish(result)
    pending = pending - 1
    if callback then callback(result) end
  end
  local cmd = vim.list_extend({ rex, '--autostart=false' }, args)
  local ok, err = pcall(vim.system, cmd, { text = true, timeout = 2000 }, vim.schedule_wrap(finish))
  if not ok then finish { code = -1, stderr = tostring(err) } end
end

local function close_block(id) run { 'block', 'close', id } end

local function close(buf)
  local preview = previews[buf]
  previews[buf] = nil
  if preview and preview.id then close_block(preview.id) end
end

local function open(event)
  local buf = event.buf
  local path = vim.api.nvim_buf_get_name(buf)
  if previews[buf] then
    if previews[buf].path == path then return end
    close(buf)
  end

  if exiting or not markdown[vim.fs.ext(path):lower()] then return end
  if vim.bo[buf].buftype ~= '' or not vim.bo[buf].buflisted or #vim.api.nvim_list_uis() == 0 then return end
  local win = vim.fn.bufwinid(buf)
  if win == -1 or vim.wo[win].previewwindow or vim.w[win].snacks_picker_preview then return end
  if vim.fn.win_gettype(win) == 'autocmd' or vim.fn.filereadable(path) == 0 then return end
  if rex == '' or viewer == '' then
    vim.notify_once('Markdown preview requires rex and md-viewer.', vim.log.levels.WARN)
    return
  end

  local preview = { path = path }
  previews[buf] = preview
  run({ 'split', '-b', anchor, '--split=right', '--focus=false', '--shell=none', '--json', '--', viewer, 'view', path }, function(result)
    local ok, split = pcall(vim.json.decode, result.stdout or '')
    local id = ok and type(split) == 'table' and type(split.block_ids) == 'table' and split.block_ids[1]
    if result.code ~= 0 or type(id) ~= 'string' or id == '' or id == anchor then
      if previews[buf] == preview then
        previews[buf] = nil
        local message = vim.trim(result.stderr or '')
        vim.notify('Markdown preview failed: ' .. (message ~= '' and message or 'No new Rex block ID'), vim.log.levels.WARN)
      end
      return
    end

    -- The buffer may have been deleted, renamed or reopened while Rex was starting.
    if previews[buf] ~= preview then
      close_block(id)
    else
      preview.id = id
    end
  end)
end

local group = vim.api.nvim_create_augroup('dotfiles-markdown-preview', { clear = true })
vim.api.nvim_create_autocmd({ 'BufWinEnter', 'BufFilePost', 'BufWritePost' }, { group = group, callback = open })
vim.api.nvim_create_autocmd({ 'BufDelete', 'BufWipeout' }, {
  group = group,
  callback = function(event) close(event.buf) end,
})
vim.api.nvim_create_autocmd('VimLeavePre', {
  group = group,
  callback = function()
    exiting = true
    for buf in pairs(previews) do
      close(buf)
    end
    if pending > 0 then vim.wait(2200, function() return pending == 0 end, 10) end
  end,
})
