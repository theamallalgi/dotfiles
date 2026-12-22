return {
	"folke/snacks.nvim",
	opts = {
		picker = {
			ui_select = false,
			prompt = "   ",
			icons = {
				ui = {
					unselected = " 󰝦  ",
					selected = " 󰐙  ",
				},
			},
			formatters = {
				file = {
					filename_first = false,
					truncate = "center",
					filename_only = false,
				},
				selected = {
					show_always = true,
					unselected = true,
				},
			},
			matcher = {
				fuzzy = true,
				smartcase = true,
				ignorecase = true,
			},
			layout = { preset = "telescope" },
			sources = {
				files = { hidden = true, exclude = { ".git" }, layout = { preset = "vertical" } },
				grep = { hidden = true, exclude = { ".git" }, layout = { preset = "vertical" } },
				recent = { layout = { preset = "select" } },
				buffers = { layout = { preset = "vscode" } },
				help = { layout = { preset = "vertical" } },
			},
			layouts = {
				vertical = {
					reverse = true,
					layout = {
						width = 0.75,
						min_width = 70,
						height = 0.9,
						min_height = 40,
						box = "vertical",
						border = "none",
						title_pos = "center",
						{ win = "preview", title = "{preview}", border = "single" },
						{ win = "list", title = "Results", height = 0.4, border = "single" },
						{ win = "input", title = "{title} {live} {flags}", height = 1, border = "single" },
					},
				},
			},
			win = {
				input = {
					keys = {
						["<C-y>"] = { "confirm", mode = { "i", "n" } },
						["<C-h>"] = {
							function()
								local picker = Snacks.picker.get()[1]
								if not picker then
									return
								end
								local items = picker:selected({ fallback = true })
								if not items or #items == 0 then
									local current = picker:current()
									items = current and { current } or {}
								end
								picker:close()
								vim.schedule(function()
									local harpoon = require("amal.core.lib.harpoon")
									local added, skipped = harpoon.add_files(items)
									harpoon.notify_result(added, skipped)
								end)
							end,
							mode = { "i", "n" },
						},
					},
				},
				list = { keys = { ["<C-y>"] = "confirm" } },
			},
		},
	},
	keys = {
		{
			"<leader>tm",
			function()
				Snacks.picker.marks()
			end,
			desc = "Show Marks",
		},
		{
			"<leader>tr",
			function()
				Snacks.picker.registers()
			end,
			desc = "Show Registers",
		},
		{
			"<leader>th",
			function()
				Snacks.picker.highlights()
			end,
			desc = "Show Highlights",
		},
		{
			"<leader>tk",
			function()
				Snacks.picker.keymaps()
			end,
			desc = "Show Keymaps",
		},
		{
			"<leader>ls",
			function()
				Snacks.picker.lsp_symbols()
			end,
			desc = "Lsp Symbols",
		},
		{
			"<leader>lS",
			function()
				Snacks.picker.lsp_workspace_symbols()
			end,
			desc = "Lsp Workspace Symbols",
		},
		{
			"<leader>e",
			function()
				Snacks.explorer()
			end,
			desc = "Open Explorer",
		},
		{
			"<space><space>",
			function()
				Snacks.picker.files()
			end,
			desc = "Fuzzy find files in cwd",
		},
		{
			"<Leader>fg",
			function()
				Snacks.picker.grep()
			end,
			desc = "Grep for a string",
		},
		{
			"<Leader>fc",
			function()
				Snacks.picker.grep_word()
			end,
			desc = "Grep string under cursor in cwd",
		},
		{
			"<Leader>bb",
			function()
				Snacks.picker.buffers()
			end,
			desc = "Show open buffers",
		},
		{
			"<Leader>o",
			function()
				Snacks.picker.recent({ layout = { preset = "select" } })
			end,
			desc = "Show recent files",
		},
		{
			"<space>tc",
			function()
				Snacks.picker.colorschemes()
			end,
			desc = "Browse Colorschemes",
		},
		{
			"<Leader>fb",
			function()
				Snacks.explorer({ cwd = vim.fn.expand("%:p:h") })
			end,
			desc = "Explorer at current buffer path",
		},
		{
			"<leader>:",
			function()
				Snacks.picker.command_history()
			end,
			desc = "Command History",
		},
	},
}
