local M = {}

M.SHELL = "com.superlogical.terminal.shell"
M.TERMINAL = "com.superlogical.terminal"
M.CONFIG_DIR = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/rex"

function M.check(result, err)
	if err ~= nil then
		error(err, 0)
	end
	return result
end

-- The Mac palette restores its old keyboard focus when the action ends.
-- Show the layer without focusing it, then request focus after the palette closes.
function M.focus_after_palette(session_id, layer_id)
	M.check(rex.exec.start({
		"/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex",
		"do", "-s", session_id, "-e", [[
			rex.sleep(0.35)
			rex.session.set_layer_state({ layer_id = rex.args.layer, state = "normal", focus = true })
		]], "layer=" .. layer_id,
	}, { detach = true, timeout = 3 }))
end

function M.block_cwd(block_id)
	if block_id == nil then
		return nil
	end
	local r = rex.block.call(M.TERMINAL, "pwd", { block_id = block_id })
	local url = r and r.pwd
	if type(url) ~= "string" then
		return nil
	end
	return (url:gsub("^file://[^/]*", ""))
end

return M
