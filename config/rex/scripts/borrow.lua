local M = {}

-- Only the temporary pane carries state, so a config reload doesn't lose the return path.
function M.label(pane, anchor)
	local function zoomed(entry)
		return entry.window.tiled_zoomed_block_id == entry.id and "1" or "0"
	end
	return "Borrowed:" .. pane.id .. ":" .. anchor.id .. ":" .. zoomed(pane) .. zoomed(anchor)
end

function M.slot(block)
	local pane, anchor, p, a = (block.label or ""):match("^Borrowed:(block:[%x%-]+):(block:[%x%-]+):([01])([01])$")
	if not pane or block.creator_name ~= "com.superlogical.terminal" then return end
	-- A label alone must never turn a running terminal into a disposable pane.
	local info = rex.block.call(block.creator_name, "process", { block_id = block.block_id })
	if not info or not info.last_exit then return end
	return { id = block.block_id, pane = pane, anchor = anchor, pane_zoom = p == "1", anchor_zoom = a == "1" }
end

function M.close(session, id)
	local _, err = rex.call("block.close", { session_id = session, block_id = id })
	if err then error(err, 0) end
end

function M.on_close(ctx, ev)
	local listed = rex.session.list_blocks({})
	for _, block in ipairs(listed and listed.blocks or {}) do
		local slot = M.slot(block)
		if slot and slot.pane == ev.block_id then
			M.close(ctx.session_id, slot.id)
		end
	end
end

return M
