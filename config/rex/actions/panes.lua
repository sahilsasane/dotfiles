local util = require("lib.util")
local check, TERMINAL = util.check, util.TERMINAL

local function shell_here(ctx)
	return rex.layout.block({ flavor = util.SHELL, options = { cwd = util.block_cwd(ctx.block_id) } })
end

rex.action({
	name = "split_here",
	title = "Split Pane Here",
	args = { direction = "string" },
	run = function(ctx, args)
		check(rex.session.new_split({
			anchor_id = ctx.block_id,
			direction = (args.direction == "down" or args.direction == "up") and "vertical" or "horizontal",
			side = (args.direction == "left" or args.direction == "up") and "before" or "after",
			layout = shell_here(ctx),
			focus = true,
		}))
	end,
})

rex.action({
	name = "floating_shell_here",
	title = "Open Floating Shell",
	run = function(ctx)
		check(rex.session.new_layer({
			bounds = { 0.1, 0.1, 0.8, 0.8 },
			layout = shell_here(ctx),
			focus = true,
		}))
	end,
})

local function float_item(window, layer)
	local names, dir, pid, lazygit = {}
	for _, block in ipairs(layer.blocks) do
		local name = block.label or "shell"
		if block.creator_name == TERMINAL then
			local proc = rex.block.call(TERMINAL, "process", { block_id = block.block_id })
			local program = proc and (proc.foreground or proc.child)
			if name:match("^LazyGit:block:") then
				name, lazygit = "LazyGit", block.block_id
			elseif name == "shell" and program then
				name = program.name or name
			end
			if program then
				dir = dir or program.cwd
				pid = pid or program.pid
			end
		end
		names[#names + 1] = name
	end
	local tab = window.label or "Untitled tab"
	if dir then dir = dir:gsub("^" .. os.getenv("HOME") .. "/", "~/") end
	return {
		id = layer.layer_id,
		title = table.concat(names, " + "),
		subtitle = dir and (tab .. "  ·  " .. dir) or tab,
		detail = pid and ("PID " .. pid) or layer.layer_id:sub(-8),
	}, lazygit
end

rex.action({
	name = "restore_float",
	title = "Restore Minimized Floating Window…",
	keywords = "float pane minimized picker",
	run = function(ctx)
		local items, lazygit = {}, {}
		for _, window in ipairs(check(rex.session.view({})).windows) do
			for _, layer in ipairs(window.layers) do
				if layer.kind == "floating" and layer.state == "minimized" then
					items[#items + 1], lazygit[layer.layer_id] = float_item(window, layer)
				end
			end
		end
		local id, reason, detail = rex.ui.pick({
			title = #items == 0 and "No minimized windows in this session" or "Restore floating window",
			placeholder = "Filter minimized windows",
			items = items,
		})
		if reason == "failed" then error(detail or "Could not open the window picker", 0) end
		if not id then return end
		-- LazyGit uses its label to return focus on q or Esc.
		if lazygit[id] and ctx.block_id then
			check(rex.session.set_block_label({ block_id = lazygit[id], label = "LazyGit:" .. ctx.block_id }))
		end
		check(rex.session.set_layer_state({ layer_id = id, state = "normal", focus = false }))
		util.focus_after_palette(ctx.session_id, id)
	end,
})

rex.action({
	name = "resize_repeat",
	title = "Resize Pane and Keep Resizing",
	args = { direction = "string" },
	run = function(ctx, args)
		rex.client.queue("pane.resize", { direction = args.direction, amount = 7 })
		rex.client.queue("client.mode.enter", { name = "resize" })
	end,
})

rex.action({
	name = "move_repeat",
	title = "Move Pane and Keep Rearranging",
	args = { direction = "string" },
	run = function(ctx, args)
		rex.client.queue("pane.move." .. args.direction)
		rex.client.queue("client.mode.enter", { name = "resize" })
	end,
})

rex.action({
	name = "clear_scrollback",
	title = "Clear Scrollback and Redraw Prompt",
	run = function(ctx)
		local modes = check(rex.block.call(TERMINAL, "modes", { block_id = ctx.block_id }))
		if modes.screen == "alternate" then
			return
		end
		check(rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = "\27k" }))
	end,
})

rex.action({
	name = "clear_input_line",
	title = "Clear Input Line",
	run = function(ctx)
		check(rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = "\21" }))
	end,
})
