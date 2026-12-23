local util = require("lib.util")
local check = util.check

local function block_rect(node, block_id)
	if node == nil then
		return nil
	end
	if node.block_id == block_id then
		return node.rect
	end
	if node.split then
		return block_rect(node.split.before, block_id) or block_rect(node.split.after, block_id)
	end
end

rex.action({
	name = "flash",
	title = "Flash Jump",
	keywords = "copy mode label hint",
	args = { copy_mode = "boolean?" },
	run = function(ctx, args)
		if not rex.block.call(util.TERMINAL, "process", { block_id = ctx.block_id }) then
			error("Focus a terminal pane first", 0)
		end
		for _, window in ipairs(check(rex.session.view({})).windows) do
			for _, layer in ipairs(window.layers) do
				local bounds = block_rect(layer.layout, ctx.block_id)
				if bounds then
					local zoomed = window.zoomed_block_id == ctx.block_id
					check(rex.session.new_layer({
						window_id = window.window_id,
						bounds = zoomed and { 0, 0, 1, 1 } or bounds,
						focus = true,
						layout = rex.layout.block({
							flavor = "sahil.flash.overlay",
							label = "Flash",
							options = {
								target = ctx.block_id,
								client = ctx.client_id,
								zoomed = zoomed,
								copy_mode = args.copy_mode,
							},
						}),
					}))
					return
				end
			end
		end
		error("Focus a terminal pane first", 0)
	end,
})
