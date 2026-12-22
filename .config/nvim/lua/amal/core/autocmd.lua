-- autocmd.lua - commands and automations to run with nvim

local api = vim.api

-- augroups
local groups = {
	no_auto_comment = api.nvim_create_augroup("NoAutoComment", { clear = true }),
	last_location = api.nvim_create_augroup("LastLocation", { clear = true }),
	close_with_q = api.nvim_create_augroup("CloseWithQ", { clear = true }),
	-- spell = api.nvim_create_augroup("Spell", { clear = true }),
	code_tags = api.nvim_create_augroup("CodeTagHighlights", { clear = true }),
	trailing_space = api.nvim_create_augroup("TrailingSpace", { clear = true }),
	strip_trailing_space = api.nvim_create_augroup("StripTrailingSpace", { clear = true }),
	help = api.nvim_create_augroup("HelpWindow", { clear = true }),
	resize = api.nvim_create_augroup("WindowResize", { clear = true }),
	shell = api.nvim_create_augroup("ShellConfig", { clear = true }),
	man = api.nvim_create_augroup("ManUnlisted", { clear = true }),
	netrw = api.nvim_create_augroup("NetrwConfig", { clear = true }),
}

-- don't auto comment new line
api.nvim_create_autocmd("BufEnter", {
	group = groups.no_auto_comment,
	command = "set formatoptions-=cro",
})

-- go to last loc when opening a buffer
api.nvim_create_autocmd("BufReadPost", {
	group = groups.last_location,
	callback = function(event)
		local mark = api.nvim_buf_get_mark(event.buf, '"')
		local line_count = api.nvim_buf_line_count(event.buf)

		if mark[1] > 0 and mark[1] <= line_count then
			pcall(api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

-- close some filetypes with <q>
api.nvim_create_autocmd("FileType", {
	group = groups.close_with_q,
	pattern = {
		"PlenaryTestPopup",
		"help",
		"lspinfo",
		"man",
		"notify",
		"qf",
		"spectre_panel",
		"startuptime",
		"tsplayground",
		"neotest-output",
		"checkhealth",
		"neotest-summary",
		"neotest-output-panel",
		"oil",
	},
	callback = function(event)
		vim.bo[event.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", {
			buffer = event.buf,
			silent = true,
			desc = "Close window",
		})
	end,
})

-- enable spell checking for certain file types
-- api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
-- 	group = groups.spell,
-- 	pattern = { "*.txt", "*.md", "*.tex" },
-- 	callback = function(event)
-- 		vim.bo[event.buf].spell = true
-- 		vim.bo[event.buf].spelllang = "en_us"
-- 	end,
-- })

-- warning message when using the arrow keys
local opts = { noremap = true, silent = true }

local warn = function()
	vim.notify("Nuh uh uh! Use the hjkl keys buddy!", vim.log.levels.WARN)
end

vim.keymap.set("n", "<Up>", warn, opts)
vim.keymap.set("n", "<Down>", warn, opts)
vim.keymap.set("n", "<Left>", warn, opts)
vim.keymap.set("n", "<Right>", warn, opts)

-- highlight developer note keywords like TODO, FIXME, etc.
local keyword_highlights = {
	TODO = "DiagnosticVirtualTextOk",
	OPTIMIZE = "DiagnosticVirtualTextOk",
	PERF = "DiagnosticVirtualTextOk",
	NOTE = "DiagnosticVirtualTextInfo",
	INFO = "DiagnosticVirtualTextInfo",
	FIXME = "DiagnosticVirtualTextError",
	FIXIT = "DiagnosticVirtualTextError",
	FIX = "DiagnosticVirtualTextError",
	ISSUE = "DiagnosticVirtualTextError",
	BUG = "DiagnosticVirtualTextError",
	HACK = "DiagnosticVirtualTextWarn",
	WARNING = "DiagnosticVirtualTextWarn",
	WARN = "DiagnosticVirtualTextWarn",
	XXX = "DiagnosticVirtualTextHint",
	STATUS = "DiagnosticVirtualTextOk",
}

-- matches are window-local, so track and clear them per window
local match_ids = {}

local function clear_window_matches(win)
	local ids = match_ids[win]
	if not ids then
		return
	end

	for _, id in ipairs(ids) do
		pcall(vim.fn.matchdelete, id, win)
	end

	match_ids[win] = nil
end

-- trailing whitespace glyphs
local trailing_ns = api.nvim_create_namespace("TrailingSpaceGlyphs")

local function refresh_trailing_spaces(buf)
	if not api.nvim_buf_is_valid(buf) or not api.nvim_buf_is_loaded(buf) then
		return
	end

	if vim.bo[buf].buftype ~= "" then
		api.nvim_buf_clear_namespace(buf, trailing_ns, 0, -1)
		return
	end

	api.nvim_buf_clear_namespace(buf, trailing_ns, 0, -1)

	local lines = api.nvim_buf_get_lines(buf, 0, -1, false)

	for row, line in ipairs(lines) do
		local start_col = line:find("%s+$")

		if start_col then
			for col = start_col - 1, #line - 1 do
				api.nvim_buf_set_extmark(buf, trailing_ns, row - 1, col, {
					virt_text = {
						{ "·", "TrailingSpace" },
					},
					virt_text_pos = "overlay",
					hl_mode = "replace",
				})
			end
		end
	end
end

local function add_window_matches(win)
	if not api.nvim_win_is_valid(win) then
		return
	end

	clear_window_matches(win)

	local buf = api.nvim_win_get_buf(win)

	if vim.bo[buf].buftype ~= "" then
		return
	end

	local ids = {}

	-- developer keywords
	for word, hl in pairs(keyword_highlights) do
		local pattern = [[\<]] .. word .. [[\>:]]
		ids[#ids + 1] = vim.fn.matchadd(hl, pattern, 10, -1, {
			window = win,
		})
	end

	match_ids[win] = ids
end

api.nvim_create_autocmd("BufWinEnter", {
	group = groups.code_tags,
	callback = function(event)
		add_window_matches(api.nvim_get_current_win())
		refresh_trailing_spaces(event.buf)
	end,
})

api.nvim_create_autocmd("WinClosed", {
	group = groups.code_tags,
	callback = function(event)
		clear_window_matches(tonumber(event.match))
	end,
})

-- refresh trailing whitespace glyphs when editing
api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
	group = groups.trailing_space,
	callback = function(event)
		refresh_trailing_spaces(event.buf)
	end,
})

-- refresh after saving
api.nvim_create_autocmd("BufWritePost", {
	group = groups.trailing_space,
	callback = function(event)
		refresh_trailing_spaces(event.buf)
	end,
})

-- diagnostics toggle
_G.diagnostics_enabled = _G.diagnostics_enabled ~= false

_G.toggle_diagnostics = function()
	_G.diagnostics_enabled = not _G.diagnostics_enabled
	vim.diagnostic.enable(_G.diagnostics_enabled)
	require("lualine").refresh()
end

-- gitsigns toggle
_G.gitsigns_enabled = false

_G.toggle_gitsigns = function()
	_G.gitsigns_enabled = not _G.gitsigns_enabled

	local gitsigns = require("gitsigns")

	for _, buf in ipairs(api.nvim_list_bufs()) do
		if api.nvim_buf_is_loaded(buf) then
			if _G.gitsigns_enabled then
				---@diagnostic disable-next-line: param-type-mismatch
				gitsigns.attach(buf)
			else
				gitsigns.detach(buf)
			end
		end
	end

	require("lualine").refresh()
end

-- custom right click context menu
-- vim.cmd([[
--   anoremenu PopUp.-sep2-                     <Nop>
--   anoremenu PopUp.Toggle\ Word\ Wrap         <cmd>set wrap!<CR>
--   anoremenu PopUp.Toggle\ Diagnostics        <cmd>lua toggle_diagnostics()<CR>
--   anoremenu PopUp.Toggle\ Gitsigns           <cmd>lua toggle_gitsigns()<CR>
-- ]])

-- trailing space highlight (fallback)
vim.api.nvim_set_hl(0, "TrailingSpace", {
	fg = "#542a91", -- slate
	bg = "#201638", -- amethyst
})

-- strip trailing spaces on save (except markdown)
api.nvim_create_autocmd("BufWritePre", {
	group = groups.strip_trailing_space,
	pattern = "*",
	callback = function(event)
		local buf = event.buf

		if vim.bo[buf].filetype == "markdown" then
			return
		end

		if vim.bo[buf].modifiable and not vim.bo[buf].binary then
			local view = vim.fn.winsaveview()
			vim.cmd([[keeppatterns %s/\s\+$//e]])
			vim.fn.winrestview(view)
		end
	end,
})

-- open help pages vertical splits
api.nvim_create_autocmd("FileType", {
	group = groups.help,
	pattern = "help",
	command = "wincmd L",
})

-- autoresize split windows
api.nvim_create_autocmd("VimResized", {
	group = groups.resize,
	command = "wincmd =",
})

-- make setup (run code)
api.nvim_create_autocmd("FileType", {
	group = groups.shell,
	pattern = "sh",
	callback = function()
		vim.opt_local.makeprg = "bash %"
		vim.opt_local.errorformat = "%f: line %l: %m,%-G%.%#"
	end,
})

-- reduce redraw cost while typing: disable cursorline/relativenumber in insert mode
-- local insert_ui_perf = vim.api.nvim_create_augroup("insert_ui_perf", { clear = true })
-- vim.api.nvim_create_autocmd("InsertEnter", {
-- 	group = insert_ui_perf,
-- 	callback = function()
-- 		vim.wo.cursorline = false
-- 		vim.wo.relativenumber = false
-- 		vim.wo.number = true
-- 	end,
-- })

-- vim.api.nvim_create_autocmd("InsertLeave", {
-- 	group = insert_ui_perf,
-- 	callback = function()
-- 		vim.wo.cursorline = true
-- 		vim.wo.relativenumber = true
-- 	end,
-- })

-- unlist man page buffers so they don't clutter the buffer list
api.nvim_create_autocmd("FileType", {
	group = groups.man,
	pattern = "man",
	callback = function(event)
		vim.bo[event.buf].buflisted = false
	end,
})

-- make netrw buf minimal
api.nvim_create_autocmd("FileType", {
	group = groups.netrw,
	pattern = "netrw",
	callback = function()
		vim.opt_local.number = false
		vim.opt_local.relativenumber = false
		vim.opt_local.signcolumn = "no"
		vim.opt_local.statuscolumn = ""
		vim.opt_local.foldcolumn = "0"
	end,
})
