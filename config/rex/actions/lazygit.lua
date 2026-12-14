local util = require("lib.util")
local check = util.check
local prefix = "LazyGit:"

local function process(block_id)
	return check(rex.block.call(util.TERMINAL, "process", { block_id = block_id }))
end

local function find_float(block_id)
	for _, window in ipairs(check(rex.session.view({})).windows) do
		for _, layer in ipairs(window.layers) do
			for _, block in ipairs(layer.blocks) do
				local caller = block.label and block.label:match("^" .. prefix .. "(.+)$")
				if layer.kind == "floating" and caller and (not block_id or block.block_id == block_id) then
					return layer.layer_id, block.block_id, caller
				end
			end
		end
	end
end

local function switch_repo(block, socket, root)
	local proc = process(block)
	if not proc.child or proc.child.name ~= "lazygit" then
		error("LazyGit is starting or has exited. Try again or close its pane.", 0)
	end
	if proc.child.cwd == root then return end
	if not proc.foreground or proc.foreground.pid ~= proc.child.pid then
		error("Finish the active LazyGit command before switching repositories", 0)
	end

	local result = check(rex.exec({ proc.child.path, "--server", socket, "--filter", root }, { timeout = 5 }))
	if not result.ok then error(result.stderr, 0) end

	local function wait_for(pattern)
		for _ = 1, 60 do
			local screen = check(rex.block.call(util.TERMINAL, "format", { block_id = block, trim = true }))
			local match = screen.content:match(pattern)
			if match then return match end
			check(rex.exec({ "/bin/sleep", "0.025" }))
		end
		error("LazyGit did not show the expected filter controls. Check its pane.", 0)
	end
	local function keys(...)
		local parts = {}
		for _, key in ipairs({ ... }) do table.insert(parts, { key = key }) end
		check(rex.block.call(util.TERMINAL, "input", { block_id = block, parts = parts }))
	end

	wait_for("Filtering by '%.'")
	if process(block).child.cwd ~= root then error("LazyGit did not switch to " .. root, 0) end
	keys("ctrl+s")
	local menu = "─Filtering─.-Stop filtering.-Cancel.-"
	local count = tonumber(wait_for(menu .. "1 of (%d+)"))
	keys("end", "up")
	wait_for(menu .. (count - 1) .. " of " .. count)
	keys("enter", "2")
end

rex.action({
	name = "lazygit_float",
	title = "Open LazyGit in Floating Pane",
	run = function(ctx)
		local foreground = process(ctx.block_id).foreground
		local dir = (foreground and foreground.cwd) or util.block_cwd(ctx.block_id)
		if not dir then error("Cannot determine the focused pane's directory", 0) end
		local git = check(rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 2 }))
		if not git.ok then error(git.stderr, 0) end
		local root = git.stdout:gsub("\n$", "")
		local socket = os.getenv("HOME") .. "/.cache/rex-lazygit/" .. ctx.session_id .. "/lg.sock"
		local layer, block = find_float()
		local label = prefix .. ctx.block_id
		if layer then
			if block == ctx.block_id then return end
			switch_repo(block, socket, root)
			check(rex.session.set_block_label({ block_id = block, label = label }))
			return check(rex.session.set_layer_state({ layer_id = layer, state = "normal", focus = true }))
		end

		return check(rex.session.new_layer({
			window_id = ctx.window_id,
			bounds = { 0.05, 0.05, 0.9, 0.9 },
			focus = true,
			layout = rex.layout.block({
				flavor = util.SHELL,
				label = label,
				options = {
					cwd = root,
					exit = { quick_exit_threshold_ms = 0 },
					command = {
						"python3", util.CONFIG_DIR .. "/scripts/lazygit-session.py", socket,
						"--override-config-file", util.CONFIG_DIR .. "/lazygit.yml",
					},
				},
			}),
		}))
	end,
})

rex.action({
	name = "lazygit_minimize",
	title = "Minimize LazyGit",
	run = function(ctx)
		local layer, _, caller = find_float(ctx.block_id)
		if not layer then return end
		check(rex.session.set_layer_state({ layer_id = layer, state = "minimized" }))
		rex.session.focus_block({ block_id = caller })
	end,
})
