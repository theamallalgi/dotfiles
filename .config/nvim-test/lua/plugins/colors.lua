---@diagnostic disable-next-line: undefined-doc-name
---@type ZitchdogConfig
local zitchOpts = { variant = "grape", transparent_bg = true, clean_mode = false }

return {
	{
		src = "https://github.com/theamallalgi/zitchdog",
		dev = "/home/amal/Documents/Developer/zitchdog",
		config = function()
			require("zitchdog").load(zitchOpts)

			vim.api.nvim_create_user_command("ZitchReload", function()
				for name in pairs(package.loaded) do
					if name:find("^zitchdog") or name:find("^lualine%.themes%.zitchdog") then
						package.loaded[name] = nil
					end
				end

				require("zitchdog").load(zitchOpts)

				local ok, lualine = pcall(require, "lualine")
				if ok then
					lualine.setup(lualine.get_config())
				end
			end, {})
		end,
	},
	{
		src = "https://github.com/craftzdog/solarized-osaka.nvim",
		config = function()
			require("solarized-osaka").setup({
				styles = {
					comments = { italic = false },
					keywords = { italic = false },
				},
				---@diagnostic disable-next-line: unused-local
				on_highlights = function(hl, c)
					hl.CursorLine = { bg = "NONE" }
				end,
			})
			-- vim.cmd.colorscheme("solarized-osaka")
		end,
	},
}
