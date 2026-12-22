---@alias LualineColors table<string, string>

---@return LualineColors
local function buildColors()
	local p = require("zitchdog.colors").setup()
	return {
		black = p.lightblack,
		darkblack = p.darkblack,
		red = p.red,
		green = p.green,
		blue = p.magenta,
		magenta = p.magenta,
		cyan = p.cyan,
		darkcyan = p.teal,
		yellow = p.yellow,
		orange = p.coral,
		lightgray = p.slate,
		inactivegray = p.graphite,
		darkred = p.maroon,
		darkgreen = p.pine,
		darkyellow = p.clay,
		darkorange = p.umber,
		-- darkgreen = "#123127",
		-- darkyellow = "#4b3b27",
		-- darkorange = "#4b2424",
	}
end

---@param c LualineColors
local function buildTheme(c)
	return {
		normal = {
			a = { fg = c.blue, bg = c.black },
			b = { fg = c.lightgray, bg = c.darkblack },
			c = { fg = c.lightgray, bg = c.darkblack },
			x = { fg = c.lightgray, bg = c.darkblack },
			y = { fg = c.red, bg = c.darkblack },
			z = { fg = c.green, bg = c.darkgreen },
		},
		insert = {
			a = { fg = c.green, bg = c.darkgreen },
			b = { fg = c.red, bg = c.darkred },
			z = { fg = c.green, bg = c.darkgreen },
			y = { fg = c.lightgray, bg = c.darkblack },
		},
		visual = {
			a = { fg = c.yellow, bg = c.darkyellow },
			b = { fg = c.red, bg = c.darkred },
			z = { fg = c.yellow, bg = c.darkyellow },
			y = { fg = c.lightgray, bg = c.darkblack },
		},
		replace = {
			a = { fg = c.red, bg = c.darkred },
			b = { fg = c.red, bg = c.darkred },
			z = { fg = c.red, bg = c.darkred },
			y = { fg = c.lightgray, bg = c.darkblack },
		},
		command = {
			a = { fg = c.orange, bg = c.darkorange },
			b = { fg = c.red, bg = c.darkred },
			z = { fg = c.orange, bg = c.darkorange },
			y = { fg = c.lightgray, bg = c.darkblack },
		},
		inactive = {
			a = { fg = c.inactivegray, bg = c.magenta },
			b = { fg = c.inactivegray, bg = c.magenta },
			c = { fg = c.inactivegray },
		},
	}
end

return {
	"nvim-lualine/lualine.nvim",
	event = "VeryLazy",
	dependencies = {
		"meuter/lualine-so-fancy.nvim",
	},
	config = function()
		local function word_count()
			local ft = vim.bo.filetype
			if ft == "tex" or ft == "text" or ft == "plaintex" then
				return "wc: " .. vim.fn.wordcount().words
			end
			return ""
		end

		local function get_listed_buffers()
			return vim.tbl_filter(function(b)
				return vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted
			end, vim.api.nvim_list_bufs())
		end

		local function buffer_count()
			local buffers = get_listed_buffers()
			local current = vim.api.nvim_get_current_buf()
			local index = 1
			for i, b in ipairs(buffers) do
				if b == current then
					index = i
					break
				end
			end
			return index .. "/" .. #buffers
		end

		local function applyLualine()
			local colors = buildColors()

			require("lualine").setup({
				options = {
					theme = buildTheme(colors),
					globalstatus = true,
					component_separators = { left = "|", right = "|" },
					-- icons_enabled = false,
					section_separators = { left = "", right = "" },
					disabled_filetypes = { "alpha" },
					fmt = string.lower,
				},
				sections = {
					lualine_a = { { "fancy_mode", width = 3 } },
					lualine_b = {},
					lualine_c = {
						{ "filename", path = 1, symbols = { modified = "󰫢 ", readonly = " " }, separator = "" },
					},
					lualine_x = {
						{
							"diagnostics",
							sources = { "nvim_diagnostic" },
							sections = { "error", "warn", "info", "hint" },
							symbols = {
								error = "󱈸 ",
								-- error = "  ",
								warn = "",
								info = "",
								hint = "",
							},
							diagnostics_color = {
								error = "DiagnosticVirtualTextError",
								warn = "DiagnosticVirtualTextWarn",
								info = "DiagnosticVirtualTextInfo",
								hint = "DiagnosticVirtualTextHint",
							},
							colored = true,
							update_in_insert = false,
							always_visible = false,
							separator = "",
							cond = function()
								return _G.diagnostics_enabled
							end,
						},
						-- { "fancy_branch", color = { fg = colors.cyan, bg = colors.darkcyan } },
						{ "fancy_branch", icon = "", color = { fg = colors.cyan, bg = colors.darkcyan } },
						"location",
						"progress",
						{
							buffer_count,
							color = { fg = colors.blue, bg = colors.black },
							cond = function()
								return #get_listed_buffers() > 1
							end,
						},
					},
					lualine_y = {
						function()
							local recording_register = vim.fn.reg_recording()
							-- if recording_register == "q" then
							-- 	return " "
							if recording_register ~= "" then
								return string.format("󰁥 (%s)", recording_register)
							else
								return ""
							end
						end,
					},
					lualine_z = {
						function()
							return _G.copilot_enabled and " " or ""
						end,
						{ word_count, color = { fg = colors.green, bg = colors.darkgreen } },
					},
				},
				inactive_sections = {},
				tabline = {},
				extensions = { "neo-tree", "lazy" },
			})
		end

		applyLualine()

		vim.api.nvim_create_autocmd("ColorScheme", {
			group = vim.api.nvim_create_augroup("LualineZitchdog", { clear = true }),
			callback = applyLualine,
		})
	end,
}
