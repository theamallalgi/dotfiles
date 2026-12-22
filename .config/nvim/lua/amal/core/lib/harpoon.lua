local M = {}

local Path = require("plenary.path")

---Add picker items to the Harpoon list.
---@param items table[]
---@return number added
---@return number skipped

function M.add_files(items)
	local harpoon = require("harpoon")
	local list = harpoon:list()
	local root = list.config.get_root_dir()
	local cwd = vim.uv.cwd()

	if not root or root == "" then
		vim.notify("Harpoon: unable to determine root directory", vim.log.levels.ERROR)
		return 0, #items
	end

	local existing = {}

	for _, item in ipairs(list.items) do
		if item and item.value then
			existing[item.value] = true
		end
	end

	local added, skipped = 0, 0

	for _, item in ipairs(items) do
		local path = item.file or item.text

		if path and path ~= "" then
			if not Path:new(path):is_absolute() then
				path = vim.fs.joinpath(cwd, path)
			end

			local relative = Path:new(path):make_relative(root)

			if vim.fn.filereadable(path) == 1 and not existing[relative] then
				list:add(list.config.create_list_item(list.config, relative))
				existing[relative] = true
				added = added + 1
			else
				skipped = skipped + 1
			end
		else
			skipped = skipped + 1
		end
	end

	return added, skipped
end

function M.notify_result(added, skipped)
	vim.notify(
		("Harpoon: added %d file%s%s"):format(
			added,
			added == 1 and "" or "s",
			skipped > 0 and (" (" .. skipped .. " skipped)") or ""
		),
		vim.log.levels.INFO
	)
end

return M
