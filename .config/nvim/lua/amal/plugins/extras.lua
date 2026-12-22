return {
	-- automatically close html/xml tags
	{
		"windwp/nvim-ts-autotag",
		ft = { "html", "xml", "javascript", "typescript", "javascriptreact", "typescriptreact", "vue", "svelte" },
		config = function()
			require("nvim-ts-autotag").setup({})
		end,
	},

	-- automatically insert matching brackets and quotes
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		config = function()
			local npairs = require("nvim-autopairs")
			npairs.setup({
				disable_in_macro = true,
				disable_in_visualblock = false,
				disable_in_replace_mode = true,
				check_ts = false,
			})
			-- disable backtick pairing in markdown.
			-- keep every other pair enabled.
			for _, rule in ipairs(npairs.get_rules("`")) do
				rule.not_filetypes = { "markdown", "mdx" }
			end
		end,
	},

	-- better Lua development experience
	{
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			-- lazily load luv (vim.uv) types only when actually used
			library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } },
			-- default and correct: also fixes lspconfig creating duplicate
			-- lua_ls workspaces per-buffer instead of sharing one
			integrations = { lspconfig = true },
		},
	},

	-- tailwind css utilities and enhancements, what's the lsp for dummy?
	-- {
	-- 	"luckasRanarison/tailwind-tools.nvim",
	-- 	ft = { "html", "css", "javascript", "typescript", "javascriptreact", "typescriptreact", "vue", "svelte" },
	-- 	config = function()
	-- 		require("tailwind-tools").setup({})
	-- 	end,
	-- },
}
