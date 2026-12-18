local bgrun = require("bgrun")
local borrow = require("borrow")
local HOME = os.getenv("HOME")
local STATE = HOME .. "/.cache/rex-watch-labels.json"

local ours = {}

local function load_state()
	local file = io.open(STATE)
	if not file then
		return
	end
	local ok, value = pcall(rex.json.decode, file:read("*a"))
	file:close()
	if ok and type(value) == "table" then
		ours = value
	end
end

local function save_state()
	local file = io.open(STATE, "w")
	if not file then
		return
	end
	file:write(rex.json.encode(ours))
	file:close()
end

local names = {}

local function tab_name(url)
	local path = url:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end)
	if names[path] then
		return names[path]
	end
	local git = rex.exec({ "git", "-C", path, "rev-parse", "--show-toplevel" }, { timeout = 2 })
	local root = git and git.ok and git.stdout:match("[^\n]+")
	local name
	if root then
		local remote = rex.exec({ "git", "-C", root, "remote", "get-url", "origin" }, { timeout = 2 })
		local url = remote and remote.ok and remote.stdout:match("[^\n]+")
		name = url and url:gsub("%.git$", ""):gsub("/$", ""):match("([^/:]+)$") or root:match("([^/]+)/?$")
	elseif path == HOME or path == HOME .. "/" then
		name = "~"
	else
		name = path:match("([^/]+)/?$") or path
	end
	names[path] = name
	return name
end

local function is_default_label(window)
	return window.label == "Window " .. window.window_id:sub(-8)
end

rex.on("block_closed", borrow.on_close)

rex.on("terminal.child_exited", function(ctx, ev)
	if ev.exit_code ~= 0 and ev.exit_code ~= 130 and ev.exit_code ~= 148 then
		bgrun.show(ctx.block_id)
	end
end)

rex.on("terminal.program_status_changed", function(ctx, ev)
	if ev.record and ev.record.state == "blocked" then bgrun.show(ctx.block_id) end
end)

rex.on("terminal.pwd_changed", function(ctx, ev)
	for _, window in ipairs(rex.session.view({}).windows or {}) do
		if window.focused_block_id == ctx.block_id then
			local name = tab_name(ev.pwd)
			local ours_to_change = is_default_label(window) or window.label == ours[window.window_id]
			if window.label ~= name and ours_to_change then
				rex.session.set_window_label({ window_id = window.window_id, label = name })
				ours[window.window_id] = name
				save_state()
			end
			return
		end
	end
end)

rex.on("window_closed", function(ctx, ev)
	if ours[ev.window_id] then
		ours[ev.window_id] = nil
		save_state()
	end
end)

load_state()
