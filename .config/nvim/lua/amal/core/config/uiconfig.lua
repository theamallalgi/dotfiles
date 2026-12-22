-- uiconfig.lua

---@diagnostic disable-next-line: unused-local
local palette = require("zitchdog.colors").setup()

-- highlight text on yank
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.hl.hl_op({
			higroup = "IncSearch",
			timeout = 300,
		})
	end,
})

-- vim.api.nvim_set_hl(0, "Search", { bg = palette.umber, fg =palette.orange  }) -- search highlights
-- vim.api.nvim_set_hl(0, "MatchParen", { bg = palette.orange, fg  = palette.umber, bold = true })
-- vim.api.nvim_set_hl(0, "MatchParen", { bg = palette.maroon, fg = palette.red, bold = true })
-- vim.api.nvim_set_hl(0, "FloatTitle", { fg = "#abb7bf", bg = "#0D0910", bold = true })
-- vim.api.nvim_set_hl(0, "Visual", { reverse = true })

-- FIXME: this will change the lazygit colors
-- vim.api.nvim_set_hl(0, "MatchParen", { bg = palette.maroon, fg = palette.red, bold = true })
-- vim.api.nvim_set_hl(0, "@punctuation.delimiter", { fg = "#abb2bf" })
vim.api.nvim_set_hl(0, "@variable", { fg = palette.cyan })
