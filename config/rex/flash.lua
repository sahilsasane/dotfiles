local TERMINAL = "com.superlogical.terminal"
local LABELS = "asdfghjklqwertyuiopzxcvbnm"
local B = rex.block_type{ name = "sahil.flash.overlay", title = "Flash" }
local style = rex.tui.style
local dim, hit, tag = style{ fg = "bright_black" }, style{ fg = "white", bold = true }, style{ fg = "black", bg = "yellow", bold = true }
local caret = style{ fg = "black", bg = "white" }

local function covered(found, match)
	for _, other in ipairs(found) do
		if other.row == match.row and other.byte <= match.last + 1 and other.last > match.last then
			return true
		end
	end
	return false
end

local function find_matches(lines, query)
	local found, blocked = {}, {}
	local needle = query:lower()
	if needle == "" then return found end
	for row, line in ipairs(lines) do
		local lower, from = line:lower(), 1
		while true do
			local s, e = lower:find(needle, from, true)
			if not s then break end
			found[#found + 1] = { row = row, byte = s, last = e }
			blocked[lower:sub(e + 1, e + 1)] = true
			from = s + 1
		end
	end
	local free = {}
	for c in LABELS:gmatch(".") do if not blocked[c] then free[#free + 1] = c end end
	local used = 0
	for i = #found, 1, -1 do
		if used == #free then break end
		if not covered(found, found[i]) then
			used = used + 1
			found[i].label = free[used]
		end
	end
	return found
end

local function set_query(self, query)
	self.state.query = query
	self.cache.matches = find_matches(self.cache.lines, query)
end

local function read_terminal(target, options)
	options.block_id = target
	local got = rex.block.call(TERMINAL, "format", options)
	return got and got.content or ""
end

local function find_cursor(target)
	local cell = { from = "cursor", to = "cursor" }
	local position = read_terminal(target, { format = "vt", extra_cursor = true, area = cell })
	local row, column = position:match("\27%[(%d+);(%d+)H")
	if not row then
		return
	end
	local text = read_terminal(target, { format = "text", area = cell })
	return { row = tonumber(row), x = tonumber(column), text = text ~= "" and text or " " }
end

function B:create()
	local text = read_terminal(self.options.target, {
		format = "text",
		area = { from = { tag = "active", x = 0, y = 0 } },
	})
	self.state.query = ""
	self.cache.lines = {}
	for line in (text .. "\n"):gmatch("(.-)\r?\n") do
		self.cache.lines[#self.cache.lines + 1] = line
	end
	self.cache.matches = {}
	self.cache.cursor = find_cursor(self.options.target)
end

function B:draw(frame)
	for y, line in ipairs(self.cache.lines or {}) do
		if y <= frame.height then frame:print(1, y, dim, line) end
	end
	local cursor = self.cache.cursor
	if cursor and not self.options.copy_mode then
		frame:print(cursor.x, cursor.row, caret, cursor.text)
	end
	for _, m in ipairs(self.cache.matches or {}) do
		local line = self.cache.lines[m.row]
		local x = rex.text.width(line:sub(1, m.byte - 1)) + 1
		frame:print(x, m.row, hit, line:sub(m.byte, m.last))
		if m.label then
			local after = x + rex.text.width(line:sub(m.byte, m.last))
			frame:print(math.min(after, frame.width), m.row, tag, m.label)
		end
	end
end

local function restore(self)
	local target = self.options.target
	if self.options.zoomed then
		return rex.session.zoom_block({ block_id = target, zoom = true })
	end
	return rex.session.focus_block({ block_id = target })
end

local function place_cursor(options, cursor, row, right)
	local function perform(action, args)
		local _, err = rex.call("client.perform", {
			client_id = options.client,
			block_id = options.target,
			action = action,
			args = args,
		})
		return err
	end
	local function move(to, count)
		if count == 0 then
			return
		end
		return perform("pane.copy_mode.move", { to = to, count = count })
	end

	local err, entered = move("line_start"), 0
	if err then
		perform("client.scroll.bottom")
	end
	while err and entered < 10 do
		entered = entered + 1
		perform("pane.copy_mode.enter")
		rex.sleep(0.04)
		err = move("line_start")
	end
	if err then
		return
	end
	if entered == 0 or not cursor then
		move("history_bottom")
		move("screen_top")
		move("line_start")
		cursor = { row = 1 }
	end
	if row < cursor.row then
		move("up", cursor.row - row)
	else
		move("down", row - cursor.row)
	end
	move("right", right)
end

local function jump(self, m)
	local options, cursor = self.options, self.cache.cursor
	local right = rex.text.width(self.cache.lines[m.row]:sub(1, m.byte - 1))
	restore(self)
	rex.after(0.03, function()
		place_cursor(options, cursor, m.row, right)
	end)
	self:close()
end

function B:key(ev)
	local key = ev.text and ev.text ~= "" and ev.text or ev.key
	if (ev.key == "esc" or ev.key == "escape") then
		restore(self)
		return self:close()
	end
	if ev.key == "backspace" then return set_query(self, self.state.query:sub(1, -2)) end
	if ev.key == "enter" and #self.cache.matches > 0 then
		return jump(self, self.cache.matches[#self.cache.matches])
	end
	if #key ~= 1 then return end
	for _, m in ipairs(self.cache.matches or {}) do
		if m.label == key then
			return jump(self, m)
		end
	end
	set_query(self, self.state.query .. key)
end
