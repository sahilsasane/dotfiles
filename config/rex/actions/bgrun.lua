local util = require("lib.util")
local bgrun = require("scripts.bgrun")

local function status(id)
	local info = rex.block.call(util.TERMINAL, "process", { block_id = id })
	if not info then return "Unknown" end
	if not info.last_exit then return "Running" end
	local code = info.last_exit.exit_code
	if code == 0 then return "Done" end
	if code == 130 or code == 148 then return "Interrupted" end
	return code and ("Exit " .. code) or "Stopped"
end

rex.action({
	name = "bgrun", title = "Show Background Job…",
	args = { command = "string?", cwd = "string?", label = "string?" },
	run = function(ctx, args)
		if args.command then
			local label = (args.label or args.command):gsub("%s+", " ")
			util.check(rex.session.new_block({
				flavor = util.SHELL, label = "bgrun:" .. ctx.block_id .. " " .. label,
				options = {
					cwd = args.cwd, shell = "none", login = false, exit = { on_completion = false },
					command = { "/bin/zsh", "-ic", '_rex_bgrun_child "$1"', "bgrun", args.command },
				},
			}))
			return
		end

		local items = {}
		for _, block in ipairs(util.check(rex.session.list_blocks({})).blocks) do
			local origin, label = bgrun.job(block)
			if origin then
				local id = block.block_id
				items[#items + 1] = {
					id = id, title = label, detail = status(id), subtitle = util.block_cwd(id),
				}
			end
		end
		table.sort(items, function(a, b) return a.id > b.id end)
		local id, why, detail = rex.ui.pick({
			title = #items == 0 and "No hidden jobs in this session" or "Show background job",
			placeholder = "Filter commands", items = items,
		})
		if why == "failed" then error(detail or "Could not open the job picker", 0) end
		if id then bgrun.show(id, ctx.block_id) end
	end,
})
