local util = require("lib.util")
local check = util.check
local atuin = "/opt/homebrew/bin/atuin"
local home = os.getenv("HOME")
local names = { ["claude-code"] = "Claude Code", codex = "Codex", opencode = "OpenCode", grok = "Grok" }
local all = "*"

local function agent_name(harness)
	if harness == all then return "All agents" end
	return names[harness] or harness:gsub("^%l", string.upper)
end

local function summary(value)
	if type(value) ~= "string" then return "" end
	local text = value:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if #text <= 140 then return text end
	-- Drop the last (possibly partial) UTF-8 character at the byte boundary.
	return text:sub(1, 141):gsub("[^\128-\191][\128-\191]*$", "") .. "…"
end

local function repo_root(dir)
	if not dir then return end
	local git = check(rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 2 }))
	if git.ok then return (git.stdout:gsub("\n$", "")) end
end

local function fetch(harness, query, root)
	local cmd = { atuin, "threads", "list", "--style", "json", "--exclude-subagents", "--limit", "2000" }
	if query then
		-- Search has no --workspace option. Apply the 100-result cap after filtering.
		cmd = { atuin, "threads", "search", "--style", "json", "--limit", root and "0" or "100" }
		if harness ~= all then
			table.insert(cmd, "--harness")
			table.insert(cmd, harness)
		end
		table.insert(cmd, "--")
		table.insert(cmd, query)
	elseif root then
		table.insert(cmd, "--workspace")
		table.insert(cmd, root)
	end
	local result = check(rex.exec(cmd, { timeout = 8 }))
	if not result.ok then error("Atuin Threads: " .. result.stderr, 0) end
	return check(rex.json.decode(result.stdout))
end

local function harnesses(recent)
	local counts, items = {}, {}
	for _, thread in ipairs(recent) do
		local id = thread.harness
		counts[id] = (counts[id] or 0) + 1
	end
	for id, count in pairs(counts) do
		items[#items + 1] = { id = id, title = agent_name(id), detail = tostring(count) }
	end
	table.sort(items, function(a, b)
		if counts[a.id] == counts[b.id] then return a.title < b.title end
		return counts[a.id] > counts[b.id]
	end)
	items[#items + 1] = { id = all, title = agent_name(all), detail = tostring(#recent) }
	return items
end

local function choices(rows, harness, root, limit)
	local items, threads = {}, {}
	local prefix = root and (root .. "/")
	for _, row in ipairs(rows) do
		local thread = row.session or row
		local id = thread.atuin_id
		local in_repo = not root or thread.cwd == root or (thread.cwd or ""):sub(1, #prefix) == prefix
		if in_repo and (harness == all or thread.harness == harness) and id and not threads[id] then
			local title = summary(thread.title)
			if title == "" then title = summary(thread.preview) end
			if title == "" then title = "Thread " .. id:sub(1, 8) end
			local agent = agent_name(thread.harness)
			local dir = (thread.cwd or ""):gsub("^" .. home .. "/", "~/")
			local branch = thread.git_branch and ("  ·  " .. thread.git_branch) or ""
			items[#items + 1] = {
				id = id,
				title = title,
				subtitle = agent .. "  ·  " .. dir .. branch,
				detail = (thread.updated_at or ""):sub(1, 10),
			}
			threads[id] = thread
			if #items == limit then break end
		end
	end
	return items, threads
end

local function prompt(options)
	local selected, reason, detail = rex.ui.pick(options)
	if reason == "failed" then error(detail or "Rex could not display the thread picker", 0) end
	return selected, reason
end

local function pick_thread(recent, harness, root)
	local agent = agent_name(harness)
	local repo = root and root:match("[^/]+$")
	local scope, query = root, nil
	local limit = root and 1999 or 2000 -- Leave room for the scope switch in Rex.
	local local_recent = recent
	if root and #recent == 2000 then local_recent = fetch(nil, nil, root) end
	while true do
		local rows = query and fetch(harness, query, scope) or (scope and local_recent or recent)
		local items, threads = choices(rows, harness, scope, query and 100 or limit)
		local title = agent .. "  ·  " .. (scope and repo or "All repositories")
		if query then title = title .. "  ·  “" .. summary(query) .. "”" end
		if #items == 0 then title = title .. "  ·  No matches" end
		if root then
			table.insert(items, 1, {
				id = "toggle-repo",
				title = scope and "Show all repositories" or ("Show only " .. repo),
			})
		end
		local selected, reason = prompt({
			title = title,
			items = items,
			placeholder = "Filter threads or search messages",
			allow_other = true,
			confirm = harness == all and "Search all messages" or ("Search " .. agent .. " messages"),
		})
		if not selected then return nil, reason end
		if selected == "toggle-repo" then
			if scope then scope = nil else scope = root end
		elseif type(selected) == "string" then
			return threads[selected]
		else
			query = selected.text:match("%S.*")
		end
	end
end

local function pick(root)
	local recent = fetch()
	local items = harnesses(recent)
	while true do
		local harness = prompt({ title = "Select agent", placeholder = "Filter agents", items = items })
		if not harness then return end
		local thread, reason = pick_thread(recent, harness, root)
		if reason ~= "cancelled" then return thread end
	end
end

local function is_dir(path)
	return path and path:sub(1, 1) == "/" and check(rex.exec({ "/bin/test", "-d", path })).ok
end

rex.action({
	name = "atuin_threads",
	title = "Resume Atuin Thread…",
	keywords = "agent codex claude history search",
	run = function(ctx)
		local proc = rex.block.call(util.TERMINAL, "process", { block_id = ctx.block_id })
		local cwd = proc and proc.foreground and proc.foreground.cwd or util.block_cwd(ctx.block_id)
		local thread = pick(repo_root(cwd))
		if not thread then return end
		local label = "Atuin:" .. thread.atuin_id
		for _, block in ipairs(check(rex.session.list_blocks({})).blocks) do
			if block.label == label and block.placement ~= "detached" then
				return check(rex.session.focus_block({ block_id = block.block_id }))
			end
		end

		local dir = thread.cwd
		if not is_dir(dir) then
			dir = rex.ui.input({
				title = "Original folder unavailable. Resume in which directory?",
				value = cwd or home,
				confirm = "Resume here",
			})
			if not dir then return end
			if not is_dir(dir) then error("Expected an existing absolute directory", 0) end
		end

		return check(rex.session.new_window({
			focus = true,
			window_label = agent_name(thread.harness) .. " · " .. thread.atuin_id:sub(-8),
			layout = rex.layout.block({
				flavor = util.SHELL,
				label = label,
				options = {
					cwd = dir,
					command = { atuin, "threads", "resume", "--", thread.atuin_id },
				},
			}),
		}))
	end,
})
