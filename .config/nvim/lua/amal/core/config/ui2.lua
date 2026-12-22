-- ui2: native Neovim 0.12+ message/cmdline UI (experimental)
-- cmdline: bottom of the screen | msg: floating window | pager: full message window

require("vim._core.ui2").enable({
	enable = false,
	msg = {
		targets = {
			[""] = "msg",
			empty = "cmd",
			bufwrite = "msg",
			confirm = "dialog",
			emsg = "pager",
			echo = "msg",
			echomsg = "msg",
			echoerr = "pager",
			completion = "cmd",
			list_cmd = "pager",
			lua_error = "pager",
			lua_print = "msg",
			progress = "msg",
			rpc_error = "pager",
			quickfix = "msg",
			search_cmd = "cmd",
			search_count = "cmd",
			shell_cmd = "pager",
			shell_err = "pager",
			shell_out = "pager",
			shell_ret = "msg",
			undo = "msg",
			verbose = "pager",
			wildlist = "cmd",
			wmsg = "msg",
			typed_cmd = "cmd",
		},
	},
})

---@type table
local ui2 = require("vim._core.ui2")

---@type string
local msgBorder = "none"

---Pin the msg window to the top-right corner of the editor.
---@return nil
local function pinTopRight()
	local win = ui2.wins and ui2.wins.msg
	if not (win and vim.api.nvim_win_is_valid(win)) then
		return
	end

	vim.api.nvim_win_set_config(win, {
		relative = "editor",
		anchor = "NE",
		row = 0,
		col = vim.o.columns,
		border = msgBorder,
	})
end

-- ui2 repositions the window itself; re-apply ours right after it does
local msgModule = ui2.msg
if msgModule and msgModule.set_pos then
	local origSetPos = msgModule.set_pos
	msgModule.set_pos = function(...)
		origSetPos(...)
		pinTopRight()
	end
end

pinTopRight()

---Highlight group per notify level (defined in your colorscheme).
---@type table<integer, string>
local levelGroups = {
	[vim.log.levels.TRACE] = "NotifyTRACEBody",
	[vim.log.levels.DEBUG] = "NotifyDEBUGBody",
	[vim.log.levels.INFO] = "NotifyINFOBody",
	[vim.log.levels.WARN] = "NotifyWARNBody",
	[vim.log.levels.ERROR] = "NotifyERRORBody",
}

---Used only if a Notify*Body group is missing from the colorscheme.
---@type table<integer, string>
local levelFallbacks = {
	[vim.log.levels.WARN] = "WarningMsg",
	[vim.log.levels.ERROR] = "ErrorMsg",
}

---Route vim.notify through nvim_echo so each message gets its level color.
---@param msg any
---@param level? integer
---@return nil
---@diagnostic disable-next-line: duplicate-set-field
vim.notify = function(msg, level)
	level = level or vim.log.levels.INFO
	local text = tostring(msg)

	local function echo()
		local group = levelGroups[level]
		if group and vim.fn.hlexists(group) == 0 then
			group = levelFallbacks[level]
		end
		vim.api.nvim_echo({ { text, group } }, true, {})
	end

	-- nvim_echo and vim.fn are not allowed in fast events
	if vim.in_fast_event() then
		vim.schedule(echo)
	else
		echo()
	end
end

---Route print() through nvim_echo so it gets its own color (MoreMsg).
---@param ... any
---@return nil
print = function(...)
	local parts = {} ---@type string[]
	for i = 1, select("#", ...) do
		parts[i] = tostring((select(i, ...)))
	end
	local text = table.concat(parts, "\t")

	local function echo()
		vim.api.nvim_echo({ { text, "MoreMsg" } }, true, {})
	end

	-- nvim_echo is not allowed in fast events
	if vim.in_fast_event() then
		vim.schedule(echo)
	else
		echo()
	end
end
