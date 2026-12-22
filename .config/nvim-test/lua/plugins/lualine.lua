return {
	{
		src = "https://github.com/nvim-lualine/lualine.nvim",
		config = function()
			require("lualine").setup({
				options = {
					theme = "auto",
					globalstatus = true,
					icons_enabled = false,
				},
			})
		end,
	},
}
