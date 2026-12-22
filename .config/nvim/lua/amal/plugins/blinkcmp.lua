return {
	{ "L3MON4D3/LuaSnip", keys = {} },
	{
		"Saghen/blink.cmp",
		version = "*",
		event = "InsertEnter",
		dependencies = {
			"rafamadriz/friendly-snippets",
			"xzbdmw/colorful-menu.nvim",
		},
		config = function()
			require("luasnip.loaders.from_vscode").lazy_load()
			require("luasnip.loaders.from_lua").load({ -- load custom snippets
				paths = vim.fn.stdpath("config") .. "/lua/amal/plugins/snippets",
			})
			-- Blink.cmp configuration
			require("blink.cmp").setup({
				fuzzy = {
					-- implementation = "lua", -- Use Lua instead of Rust, Slower but no setup needed.
				},
				snippets = { preset = "luasnip" },
				sources = {
					default = { "lazydev", "lsp", "path", "snippets", "buffer" },
					providers = {
						lazydev = {
							name = "LazyDev",
							module = "lazydev.integrations.blink",
							score_offset = 100,
						},
					},
				},
				completion = {
					menu = {
						border = "none",
						scrolloff = 1,
						scrollbar = false,
						draw = {
							columns = {
								{ "kind_icon" },
								{ "label", "label_description", gap = 1 },
								{ "kind" },
								{ "source_name" },
							},
							-- components = {
							-- 	kind_icon = {
							-- 		text = function(ctx)
							-- 			if ctx.kind == "Keyword" then
							-- 				return "󰌆"
							-- 			elseif ctx.kind == "Snippet" then
							-- 				return "󰅴"
							-- 			end
							--
							-- 			return ctx.kind_icon
							-- 		end,
							-- 	},
							-- },
						},
					},
					documentation = {
						window = {
							border = "single",
							scrollbar = false,
						},
						auto_show = true,
						auto_show_delay_ms = 500,
					},
				},
				cmdline = {
					enabled = true,
					completion = { ghost_text = { enabled = false } },
				},
				keymap = {
					["<C-j>"] = { "select_next", "fallback" },
					["<C-k>"] = { "select_prev", "fallback" },
					["<C-b>"] = { "scroll_documentation_up", "fallback" },
					["<C-f>"] = { "scroll_documentation_down", "fallback" },
					["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
					["<C-e>"] = { "hide", "fallback" },
					["<C-y>"] = { "accept", "fallback" },
					-- ["<CR>"] = { "accept", "fallback" },
				},
			})
		end,
	},
}
