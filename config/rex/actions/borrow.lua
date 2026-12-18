local util = require("lib.util")
local borrow = require("scripts.borrow")
local check = util.check

local function panes()
	local by_id, entries, slots = {}, {}, {}
	for index, window in ipairs(check(rex.session.view({})).windows) do
		local tab = window.label
		if not tab or tab == "Window " .. window.window_id:sub(-8) then tab = "Tab " .. index end
		for _, layer in ipairs(window.layers) do
			for _, block in ipairs(layer.blocks) do
				local entry = { id = block.block_id, block = block, window = window, tab = tab, layer = layer }
				by_id[entry.id] = entry
				local slot = borrow.slot(block)
				if slot then
					slots[#slots + 1] = slot
					entry.slot = slot
				elseif layer.kind == "tiled" and block.creator_name == util.TERMINAL then
					entries[#entries + 1] = entry
				end
			end
		end
	end
	for _, slot in ipairs(slots) do
		local pane = by_id[slot.pane]
		if pane then
			pane.window.borrowed = slot
			pane.busy = true
			if by_id[slot.anchor] then by_id[slot.anchor].busy = true end
		end
	end
	return by_id, entries
end

local function describe(entry)
	local info = rex.block.call(util.TERMINAL, "process", { block_id = entry.id })
	local proc = info and (info.foreground or info.child)
	local name = entry.block.label
	if not name or name == "shell" then name = proc and proc.name or "shell" end
	local dir = proc and proc.cwd or util.block_cwd(entry.id)
	return name, dir, proc
end

local function pick(anchor, entries)
	local _, cwd = describe(anchor)
	local git = cwd and rex.exec({ "git", "-C", cwd, "rev-parse", "--show-toplevel" }, { timeout = 2 })
	local root = git and git.ok and git.stdout:match("[^\n]+") or cwd
	local items, others = {}, {}
	for _, entry in ipairs(entries) do
		if entry.window ~= anchor.window and not entry.busy then
			local name, dir, proc = describe(entry)
			local same = root and dir and (dir == root or dir:sub(1, #root + 1) == root .. "/")
			if dir then dir = dir:gsub("^" .. os.getenv("HOME") .. "/", "~/") end
			table.insert(same and items or others, {
				id = entry.id, title = name .. "  ·  " .. entry.tab, subtitle = dir,
				detail = proc and (proc.name == name and ("PID " .. proc.pid) or proc.name) or "Exited",
			})
		end
	end
	for _, item in ipairs(others) do items[#items + 1] = item end
	local id, why, detail = rex.ui.pick({
		title = #items == 0 and "No panes to borrow from other tabs" or "Borrow a pane",
		placeholder = "Filter by program, tab or directory", items = items,
	})
	if why == "failed" then error(detail or "Could not open the pane picker", 0) end
	return id
end

local function start(ctx, anchor, pane)
	local name = describe(pane)
	local message = name .. "  ·  Borrowed by " .. anchor.tab .. "\nPress Ctrl-Space, then b to return it."
	local split = check(rex.session.new_split({
		anchor_id = anchor.id, direction = "vertical", side = "after", ratio = 0.65, focus = false,
		layout = rex.layout.block({
			flavor = util.SHELL, label = borrow.label(pane, anchor),
			options = {
				shell = "none", login = false, exit = { on_completion = false },
				command = { "/usr/bin/printf", "%s\n", (message:gsub("[\r\27]", " ")) },
			},
		}),
	}))
	local slot = split.block_ids[1]
	local _, err = rex.session.swap_blocks({ block_id = pane.id, other_block_id = slot })
	if err then
		borrow.close(ctx.session_id, slot)
		error(err, 0)
	end
	if anchor.window.tiled_zoomed_block_id == anchor.id then
		check(rex.session.zoom_block({ window_id = anchor.window.window_id, zoom = false }))
	end
end

local function finish(ctx, slot, by_id)
	local pane, anchor = by_id[slot.pane], by_id[slot.anchor]
	if not pane then error("The borrowed pane is no longer in this session's layout", 0) end
	-- Focus follows the active block through a swap. Keep the caller in their tab.
	if ctx.block_id == pane.id and anchor and anchor.window == pane.window then
		check(rex.session.focus_block({ block_id = anchor.id }))
	end
	check(rex.session.swap_blocks({ block_id = pane.id, other_block_id = slot.id }))
	if ctx.block_id == slot.id then check(rex.session.focus_block({ block_id = pane.id })) end
	borrow.close(ctx.session_id, slot.id)
	if slot.pane_zoom or slot.anchor_zoom then
		for _, window in ipairs(check(rex.session.view({})).windows) do
			local focused = window.focused_block_id
			if (slot.pane_zoom and focused == slot.pane) or (slot.anchor_zoom and focused == slot.anchor) then
				check(rex.session.zoom_block({ window_id = window.window_id, zoom = true }))
			end
		end
	end
end

rex.action({
	name = "borrow_pane", title = "Borrow or Return Pane…",
	keywords = "swap tab split temporary",
	run = function(ctx)
		local by_id, entries = panes()
		local current = by_id[ctx.block_id]
		if not current then return end
		local slot = current.slot or current.window.borrowed
		if slot then return finish(ctx, slot, by_id) end
		if current.layer.kind ~= "tiled" then error("Borrow from a tiled pane", 0) end
		local id = pick(current, entries)
		if not id then return end

		-- The picker can stay open while panes move or close on another client.
		local live = panes()
		local anchor, pane = live[ctx.block_id], live[id]
		if not anchor or not pane or anchor.window.borrowed or pane.busy or pane.slot
			or anchor.window == pane.window or anchor.layer.kind ~= "tiled" or pane.layer.kind ~= "tiled" then
			error("The layout changed. Pick a pane again.", 0)
		end
		start(ctx, anchor, pane)
	end,
})
