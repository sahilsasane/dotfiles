local M = {}

-- Keep the origin on the detached block so a watcher restart loses no routing information.
function M.job(block)
	if block.placement == "detached" then
		return (block.label or ""):match("^bgrun:(block:[%x%-]+) (.+)$")
	end
end

function M.show(id, anchor)
	-- The job may have failed and opened while the picker was on screen.
	local listed, err = rex.session.list_blocks({})
	if err then error(err, 0) end
	for _, block in ipairs(listed.blocks) do
		if block.block_id == id then
			local origin, label = M.job(block)
			if not origin then return end
			local _, move_err = rex.session.move_block({
				block_id = id, anchor_block_id = anchor or origin,
				direction = "vertical", side = "after", ratio = 0.7,
			})
			if move_err then error(move_err, 0) end
			rex.session.set_block_label({ block_id = id, label = label })
			return
		end
	end
end

return M
