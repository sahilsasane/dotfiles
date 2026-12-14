local util = require("lib.util")
local logseq = os.getenv("HOME") .. "/.local/bin/logseq"
local graph = "mine"

local function repo_name(block)
	local proc = rex.block.call(util.TERMINAL, "process", { block_id = block })
	local cwd = proc and proc.foreground and proc.foreground.cwd or util.block_cwd(block)
	if not cwd then return end
	local git = util.check(rex.exec({ "git", "-C", cwd, "rev-parse", "--show-toplevel" }, { timeout = 2 }))
	if git.ok then return git.stdout:match("([^/]+)\n$") end
end

local function capture(ctx, kind)
	local repo = repo_name(ctx.block_id)
	local title = kind == "task" and "Quick TODO" or "Quick note"
	local text, reason, detail = rex.ui.input({
		title = repo and (title .. " · " .. repo) or title,
		placeholder = "Add to today's journal",
		confirm = kind == "task" and "Create TODO" or "Save to Logseq",
	})
	if reason == "failed" then error(detail or "Could not open quick capture", 0) end
	if not text or not text:find("%S") then return end

	local link = repo and ("[[" .. repo .. "]] ") or ""
	local content = os.date("%H:%M") .. " " .. link .. text
	-- Omitting the target lets Logseq append to today's journal.
	local cmd = { logseq, "upsert", kind, "--graph", graph, "--content", content, "--output", "json" }
	if kind == "task" then
		table.insert(cmd, "--status")
		table.insert(cmd, "todo")
	end
	local result = util.check(rex.exec(cmd, { timeout = 12 }))
	local response = rex.json.decode(result.stdout)
	if not result.ok or not response or response.status ~= "ok" then
		local message = response and response.error and response.error.message
		error(message or result.stderr:match("%S.*") or "Logseq could not save the journal entry", 0)
	end
end

rex.action({
	name = "logseq_capture",
	title = "Quick Note in Logseq…",
	keywords = "journal capture note",
	run = function(ctx) capture(ctx, "block") end,
})

rex.action({
	name = "logseq_todo",
	title = "Quick TODO in Logseq…",
	keywords = "journal capture task",
	run = function(ctx) capture(ctx, "task") end,
})
