---@type string[]
local parsers = {
	"lua",
	"javascript",
	"python",
	"vim",
	"vimdoc",
	"cpp",
	"c",
	"markdown",
	"markdown_inline",
	"tsx",
	"rust",
	"toml",
}

---@type integer
local maxFileSize = 100 * 1024 -- 100 KB

---@type table<string, string>
local maps = {
	af = "@function.outer",
	["if"] = "@function.inner",
	ac = "@class.outer",
	ic = "@class.inner",
	aa = "@parameter.outer",
	ia = "@parameter.inner",
	-- al = "@loop.outer",
	il = "@loop.inner",
	ai = "@conditional.outer",
	ii = "@conditional.inner",
	["a/"] = "@comment.outer",
	["i/"] = "@comment.inner",
	["a="] = "@assignment.outer",
	["i="] = "@assignment.inner",
	iL = "@assignment.lhs",
	iR = "@assignment.rhs",
	aF = "@call.outer",
	iF = "@call.inner",
	ar = "@return.outer",
	ir = "@return.inner",
	["a;"] = "@statement.outer",
	iN = "@number.inner",
}

---@param buf integer
---@return boolean
local function isTooBig(buf)
	local stats = vim.uv.fs_stat(vim.api.nvim_buf_get_name(buf))
	return stats ~= nil and stats.size > maxFileSize
end

return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",

	dependencies = {
		{ "nvim-treesitter/nvim-treesitter-textobjects", branch = "main" },
	},

	config = function()
		require("nvim-treesitter").setup()
		require("nvim-treesitter").install(parsers)

		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("userTreesitter", { clear = true }),
			callback = function(ev)
				local lang = vim.treesitter.language.get_lang(ev.match)
				if not lang or lang == "vim" or isTooBig(ev.buf) then
					return
				end

				if pcall(vim.treesitter.start, ev.buf, lang) then
					vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end,
		})

		-- mdx
		vim.filetype.add({ extension = { mdx = "mdx" } })
		vim.treesitter.language.register("markdown", "mdx")

		require("nvim-treesitter-textobjects").setup({
			select = { lookahead = true },
		})

		local select = require("nvim-treesitter-textobjects.select")

		for lhs, capture in pairs(maps) do
			vim.keymap.set({ "x", "o" }, lhs, function()
				select.select_textobject(capture, "textobjects")
			end, { silent = true, desc = capture })
		end
	end,
}
