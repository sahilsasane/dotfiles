require("actions.panes")
require("actions.citations")
require("actions.extrakto")
require("actions.lazygit")
require("actions.logseq")
require("actions.threads")
require("actions.workspace")

rex.set("resume.trust.nvim", {
	command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})

local PREFIX = "ctrl+space>"

rex.bind("cmd+k", "clear_scrollback")
rex.bind("cmd+backspace", "clear_input_line")

rex.bind("alt+h", "pane.focus", { direction = "left" })
rex.bind("alt+j", "pane.focus", { direction = "down" })
rex.bind("alt+k", "pane.focus", { direction = "up" })
rex.bind("alt+l", "pane.focus", { direction = "right" })

rex.bind(PREFIX .. "ctrl+space", "pane.send_key", { key = "ctrl+space" })
rex.bind(PREFIX .. "r", "client.config.reload")
rex.bind(PREFIX .. "ctrl+e", "extrakto")
rex.bind(PREFIX .. "ctrl+p", "floating_shell_here")
rex.bind(PREFIX .. "f", "restore_float")
rex.bind(PREFIX .. "q", "quote_to_agent")
rex.bind(PREFIX .. "shift+q", "quote_selection")
rex.bind(PREFIX .. "g", "lazygit_float")
rex.bind(PREFIX .. "ctrl+n", "logseq_capture")
rex.bind(PREFIX .. "shift+n", "logseq_todo")
rex.bind(PREFIX .. "t", "atuin_threads")

rex.bind(PREFIX .. "h", "resize_repeat", { direction = "left" })
rex.bind(PREFIX .. "j", "resize_repeat", { direction = "down" })
rex.bind(PREFIX .. "k", "resize_repeat", { direction = "up" })
rex.bind(PREFIX .. "l", "resize_repeat", { direction = "right" })
rex.bind(PREFIX .. "shift+h", "move_repeat", { direction = "left" })
rex.bind(PREFIX .. "shift+j", "move_repeat", { direction = "down" })
rex.bind(PREFIX .. "shift+k", "move_repeat", { direction = "up" })
rex.bind(PREFIX .. "shift+l", "move_repeat", { direction = "right" })
rex.bind(PREFIX .. "=", "pane.balance")

rex.mode("resize", { exclusive = true })
rex.bind("resize/h", "pane.resize", { direction = "left", amount = 1 })
rex.bind("resize/j", "pane.resize", { direction = "down", amount = 1 })
rex.bind("resize/k", "pane.resize", { direction = "up", amount = 1 })
rex.bind("resize/l", "pane.resize", { direction = "right", amount = 1 })
rex.bind("resize/shift+h", "pane.move.left")
rex.bind("resize/shift+j", "pane.move.down")
rex.bind("resize/shift+k", "pane.move.up")
rex.bind("resize/shift+l", "pane.move.right")
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/q", "client.mode.exit")

rex.bind(PREFIX .. "z", "pane.zoom")
rex.bind(PREFIX .. "o", "pane.focus_next")
rex.bind(PREFIX .. "x", "pane.close")
rex.bind(PREFIX .. "m", "pane.move_to_new_tab")
rex.bind(PREFIX .. "shift+7", "client.tab.close")
rex.bind(PREFIX .. "n", "client.tab.next")
rex.bind(PREFIX .. "p", "client.tab.previous")
rex.bind(PREFIX .. ",", "client.tab.rename")
rex.bind(PREFIX .. "ctrl+v", "session.rename")
rex.bind(PREFIX .. "ctrl+f", "session.switch")

rex.bind(PREFIX .. "w", "workspace")

local function md_viewer_pane(block)
	if block == nil then
		return false
	end
	local terminal = "com.superlogical.terminal"
	local process = rex.block.call(terminal, "process", { block_id = block })
	if process ~= nil then
		return process.foreground ~= nil and process.foreground.name == "md-viewer"
	end
	local listed = rex.session.list_blocks({})
	for _, entry in ipairs((listed or {}).blocks or {}) do
		if entry.block_id == block then
			return entry.label == "md-viewer"
		end
	end
	return false
end

rex.action({
	name = "md_viewer_find",
	title = "Find (md-viewer aware)",
	description = "Opens md-viewer's find in an md-viewer pane and Rex's Find everywhere else.",
	run = function(ctx, args)
		if md_viewer_pane(ctx.block_id) then
			local _, err =
				rex.block.call("com.superlogical.terminal", "write", { block_id = ctx.block_id, data = "\27[102;9u" })
			if err == nil then
				return { target = "md-viewer" }
			end
		end
		rex.client.queue("client.find.open")
		return { target = "rex" }
	end,
})

rex.bind("cmd+f", "md_viewer_find")
