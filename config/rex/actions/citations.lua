local util = require("lib.util")
local check, terminal = util.check, util.TERMINAL
local pasteboard = util.CONFIG_DIR .. "/scripts/citation-pasteboard.js"
local agents = {
	codex = "Codex", claude = "Claude Code", opencode = "OpenCode", pi = "Pi",
	gemini = "Gemini", copilot = "Copilot", grok = "Grok", crush = "Crush", vibe = "Vibe",
}

local function foreground(id)
	local info = rex.block.call(terminal, "process", { block_id = id })
	return info and info.foreground
end

local function agent(proc)
	for _, field in ipairs({ "invoked_path", "argv0", "name" }) do
		local name = (proc[field] or ""):match("([^/]+)$")
		if agents[name] then return agents[name] end
	end
end

local function capture(mode, snapshot)
	local result = check(rex.exec({ "/usr/bin/osascript", "-l", "JavaScript", pasteboard, mode },
		{ stdin = snapshot, timeout = 5 }))
	if not result.ok then error("Could not capture the selection: " .. result.stderr, 0) end
	return result.stdout
end

local function quote(text)
	local lines, margin = {}, math.huge
	for raw in (text:gsub("\r\n?", "\n") .. "\n"):gmatch("(.-)\n") do
		local line = raw:gsub("%s+$", "")
		if line ~= "" then margin = math.min(margin, #line:match("^%s*")) end
		if line ~= "" or #lines > 0 then lines[#lines + 1] = line end
	end
	while lines[#lines] == "" do table.remove(lines) end
	if #lines == 0 then return end
	for i, line in ipairs(lines) do
		lines[i] = line == "" and ">" or "> " .. line:sub(margin + 1)
	end
	return table.concat(lines, "\n")
end

local function repo(dir)
	if not dir then return end
	local git = rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 2 })
	if git and git.ok then return git.stdout end
end

local function source_reference(source)
	local label
	local listed = rex.session.list_blocks({})
	for _, block in ipairs(listed and listed.blocks or {}) do
		if block.block_id == source.id then
			label = block.label
			break
		end
	end
	if not label or label == "shell" then label = source.proc and source.proc.name or "Terminal" end
	local dir = source.proc and source.proc.cwd or util.block_cwd(source.id)
	local location = label .. (dir and (" · " .. dir) or "")
	return "Source: " .. location:gsub("%c", " ") .. "\n`rex capture -b " .. source.id .. " --trim`"
end

local function pick_agent(source)
	local targets, items = {}, {}
	for _, window in ipairs(check(rex.session.view({})).windows) do
		for _, layer in ipairs(window.layers) do
			for _, block in ipairs(layer.blocks) do
				local id = block.block_id
				local proc = block.creator_name == terminal and foreground(id)
				local name = proc and agent(proc)
				if name then
					local dir = (proc.cwd or ""):gsub("^" .. os.getenv("HOME") .. "/", "~/")
					local status = layer.state == "minimized" and " · minimized" or ""
					if id == source.id then status = " · current pane" end
					items[#items + 1] = {
						id = id, title = name .. "  ·  " .. (window.label or "Untitled tab"),
						subtitle = dir .. status, detail = "PID " .. proc.pid,
					}
					targets[id] = { id = id, proc = proc, name = name, layer = layer }
				end
			end
		end
	end
	if #items == 0 then return nil, "copy" end
	if #items == 1 then return targets[items[1].id] end

	local root = source.proc and repo(source.proc.cwd)
	if root then
		local ordered, others = {}, {}
		for _, item in ipairs(items) do
			local same = repo(targets[item.id].proc.cwd) == root
			table.insert(same and ordered or others, item)
		end
		for _, item in ipairs(others) do table.insert(ordered, item) end
		items = ordered
	end
	local id = rex.ui.pick({ title = "Quote to agent", placeholder = "Filter running agents", items = items })
	return targets[id]
end

local function can_paste(target)
	local modes = rex.block.call(terminal, "modes", { block_id = target.id })
	for _, mode in ipairs(modes and modes.modes or {}) do
		if mode.name == "bracketed_paste" and mode.set then
			local live = foreground(target.id)
			return live and target.proc and live.pid == target.proc.pid and agent(live) == agent(target.proc)
		end
	end
	return false
end

local function has_draft(id)
	local screen = rex.block.call(terminal, "format", {
		block_id = id, area = { from = { tag = "active", x = 0, y = 0 }, to = "cursor" },
	})
	local line = (screen and screen.content or ""):match("[^\n]*$")
	line = line:gsub("[^\128-\191][\128-\191]*$", ""):gsub("\194\160", " ")
	return line:gsub("^%s*❯", ""):gsub("^%s*›", ""):find("%S") ~= nil
end

local function copy(text)
	local result = check(rex.exec({ "/usr/bin/pbcopy" }, { stdin = text, env = { LC_CTYPE = "UTF-8" } }))
	if not result.ok then error("Could not copy citation", 0) end
end

local function focus(ctx, target)
	if target.id == ctx.block_id then return end
	if target.layer.state == "minimized" then
		check(rex.session.set_layer_state({ layer_id = target.layer.layer_id, state = "normal", focus = false }))
	end
	check(rex.exec.start({
		"/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex",
		"do", "-s", ctx.session_id, "-e", [[
			rex.sleep(0.35)
			rex.session.focus_block({ block_id = rex.args.target })
		]], "target=" .. target.id,
	}, { detach = true, timeout = 3 }))
end

local function insert(ctx, source, text, current)
	local target, fallback = source, nil
	if not current then target, fallback = pick_agent(source) end
	if not target and not fallback then return end
	local preview = text:match("^> ([^\n]*)") or ""
	if #preview > 80 then preview = preview:sub(1, 81):gsub("[^\128-\191][\128-\191]*$", "") .. "…" end
	local comment = rex.ui.input({
		title = target and ("Quote to " .. target.name) or "No running agent · Copy citation",
		placeholder = "Optional comment on “" .. preview .. "”",
		confirm = target and "Insert citation" or "Copy citation",
	})
	if not comment then return end
	if not current then text = text .. "\n\n" .. source.reference end
	comment = comment:match("^%s*(.-)%s*$")
	if comment ~= "" then text = text .. "\n\n" .. comment end
	if not target then return copy(text) end

	local prefix = has_draft(target.id) and "\n\n" or ""
	if can_paste(target) then
		local ok = rex.block.call(terminal, "input", {
			block_id = target.id, parts = { { paste = prefix .. text } },
		})
		if ok then return focus(ctx, target) end
	end
	local choice = rex.ui.pick({
		title = "Destination changed or paste unavailable",
		items = { { id = "copy", title = "Copy citation to clipboard" } },
	})
	if choice == "copy" then copy(text) end
end

local pending = {}
local function register(name, title, current)
	rex.action({
		name = name, title = title, args = { finish = "boolean?" },
		run = function(ctx, args)
			local id = ctx.block_id
			if not id then return end
			if args.finish then
				local source = pending[id]
				pending[id] = nil
				if not source then return end
				local text = quote(capture("take", source.snapshot))
				source.snapshot = nil
				if text then insert(ctx, source, text, current) end
				return
			end
			local proc = foreground(id)
			local source = { id = id, proc = proc, name = "current pane" }
			if not current then source.reference = source_reference(source) end
			source.snapshot = capture("save")
			rex.client.queue("pane.copy")
			local app = proc and agent(proc)
			if app == "Codex" or app == "Claude Code" then
				rex.client.queue("pane.send_key", { key = "cmd+c" })
			end
			rex.client.queue(name, { finish = true })
			pending[id] = source
		end,
	})
end

register("quote_to_agent", "Quote Selection to Agent…", false)
register("quote_selection", "Quote Selection in Current Pane…", true)
