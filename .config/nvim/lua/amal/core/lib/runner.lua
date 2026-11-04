-- lib: runner -- run the current buffer

---@class Runner
---@field cmd string[]|fun(bufnr: integer): string[]
---@field terminal_cmd? string[]|fun(bufnr: integer): string[]
---@field name string
---@field stdin boolean|fun(bufnr: integer): boolean
---@field output_filetype string
---@field terminal_cwd? string|fun(bufnr: integer): string

local M = {}

---@type table<string, Runner>
M.runners = {}

---@type integer?
local terminal_win

---@type integer?
local terminal_job

---@type integer?
local terminal_source_buf

---@type integer?
local terminal_buf

---@type table<string, string>
local defaultLinks = {
	RunnerNormal = "NormalFloat",
	RunnerBorder = "FloatBorder",
	RunnerTitle = "FloatTitle",
	RunnerError = "DiagnosticError",
	RunnerWarn = "DiagnosticWarn",
	RunnerHint = "DiagnosticHint",
}

for name, target in pairs(defaultLinks) do
	vim.api.nvim_set_hl(0, name, { link = target, default = true })
end

---@class RunnerPadding
---@field top integer
---@field right integer
---@field bottom integer
---@field left integer

---@type RunnerPadding
local padding = { top = 1, right = 1, bottom = 0, left = 1 }

local ns = vim.api.nvim_create_namespace("runner")

-- First matching rule wins per line.
-- Patterns run on the lowercased line.
---@type { hl: string, patterns: string[] }[]
local rules = {
	{
		hl = "RunnerError",
		patterns = {
			"%f[%w]%w*error%f[%W]%[?%w*%]?",
			"%f[%w]%w*exception",
			"traceback",
			"panicked",
			"fatal",
		},
	},
	{ hl = "RunnerWarn", patterns = { "%f[%w]warn%w*", "deprecated" } },
	{ hl = "RunnerHint", patterns = { "%f[%w]note%f[%W]", "%f[%w]help%f[%W]" } },
}

---@param ft string
---@param config {
---@field cmd string[]|fun(bufnr: integer): string[],
---@field terminal_cmd? string[]|fun(bufnr: integer): string[],
---@field terminal_cwd? string|fun(bufnr: integer): string,
---@field name? string,
---@field stdin? boolean|fun(bufnr: integer): boolean
---}
function M.register(ft, config)
	M.runners[ft] = vim.tbl_extend("force", {
		name = ft,
		output_filetype = ft .. "-output",
		stdin = true,
	}, config)
end

-- Only stderr lines are scanned, so stdout text like "error" is never colored.
---@param buf integer
---@param lines string[] padded buffer lines
---@param errMask table<integer, boolean> output index -> true when the line came from stderr
---@param offset integer lines added above the output (top padding)
local function highlight(buf, lines, errMask, offset)
	for i, isErr in pairs(errMask) do
		if isErr then
			local row = i + offset
			local lower = lines[row]:lower()

			for _, rule in ipairs(rules) do
				local hit = false

				for _, pattern in ipairs(rule.patterns) do
					local s, e = lower:find(pattern)

					if s then
						vim.api.nvim_buf_set_extmark(buf, ns, row - 1, s - 1, {
							end_col = e,
							hl_group = rule.hl,
						})
						hit = true
						break
					end
				end

				if hit then
					break
				end
			end
		end
	end
end

---@param config Runner
---@param lines string[]
---@param isErr table<integer, boolean>
---@param exitCode integer
local function showOutput(config, lines, isErr, exitCode)
	local output, errMask = {}, {}

	for i, l in ipairs(lines) do
		if l ~= "" then
			output[#output + 1] = l
			errMask[#output] = isErr[i]
		end
	end

	if #output == 0 then
		output = { "*no output*" }
	end

	local left = string.rep(" ", padding.left)
	local right = string.rep(" ", padding.right)

	local padded = vim.tbl_map(function(l)
		return left .. l .. right
	end, output)

	for _ = 1, padding.top do
		table.insert(padded, 1, "")
	end

	for _ = 1, padding.bottom do
		table.insert(padded, "")
	end

	local buf = vim.api.nvim_create_buf(false, true)

	vim.api.nvim_buf_set_lines(buf, 0, -1, false, padded)
	highlight(buf, padded, errMask, padding.top)

	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = config.output_filetype

	local width = 20

	for _, l in ipairs(padded) do
		width = math.max(width, vim.fn.strdisplaywidth(l))
	end

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		anchor = "SW",
		row = vim.o.lines - vim.o.cmdheight - 1,
		col = 0,
		width = math.min(width, math.floor(vim.o.columns * 0.8)),
		height = math.min(#padded, 12 + padding.top + padding.bottom),
		style = "minimal",
		border = "single",
		title = exitCode == 0 and ("   " .. config.name .. " ") or (" " .. config.name .. " error "),
		title_pos = "left",
	})

	vim.wo[win].winhighlight = "NormalFloat:RunnerNormal,FloatBorder:RunnerBorder,FloatTitle:RunnerTitle"

	local close = function()
		if vim.api.nvim_win_is_valid(win) then
			vim.api.nvim_win_close(win, true)
		end
	end

	vim.keymap.set("n", "q", close, { buffer = buf, nowait = true })
	vim.keymap.set("n", "<Esc>", close, { buffer = buf, nowait = true })
end

---@param bufnr integer
---@return string
local function defaultCwd(bufnr)
	local filepath = vim.api.nvim_buf_get_name(bufnr)

	if filepath == "" then
		return vim.fn.getcwd()
	end

	return vim.fn.fnamemodify(filepath, ":h")
end

---@param bufnr integer
---@param config Runner
---@param startinsert boolean
local function runTerminal(bufnr, config, startinsert)
	local filepath = vim.api.nvim_buf_get_name(bufnr)

	if filepath == "" then
		vim.notify("runner: save the file before running it", vim.log.levels.ERROR)
		return
	end

	if not config.terminal_cmd then
		vim.notify("runner: no interactive command configured for '" .. config.name .. "'", vim.log.levels.ERROR)
		return
	end

	-- Save the source before switching to the terminal.
	vim.api.nvim_buf_call(bufnr, function()
		vim.cmd("write")
	end)

	local cmd = type(config.terminal_cmd) == "function" and config.terminal_cmd(bufnr) or config.terminal_cmd

	if not cmd or vim.tbl_isempty(cmd) then
		return
	end

	local cwd = config.terminal_cwd or defaultCwd

	if type(cwd) == "function" then
		cwd = cwd(bufnr)
	end

	-- Stop the previous process, if it is still running.
	if terminal_job and terminal_job > 0 then
		pcall(vim.fn.jobstop, terminal_job)
	end

	-- Reuse the existing split instead of creating a new one.
	if terminal_win and vim.api.nvim_win_is_valid(terminal_win) then
		vim.api.nvim_set_current_win(terminal_win)
	else
		vim.cmd("botright 15split")
		terminal_win = vim.api.nvim_get_current_win()
	end

	local buf = vim.api.nvim_create_buf(false, true)
	terminal_buf = buf
	terminal_source_buf = bufnr

	vim.api.nvim_win_set_buf(terminal_win, buf)

	vim.bo[buf].bufhidden = "wipe"

	terminal_job = vim.fn.termopen(cmd, {
		cwd = cwd,
		on_exit = function(_, _, _)
			-- Keep the terminal visible after the program exits,
			-- so its output can still be inspected.
		end,
	})

	if terminal_job <= 0 then
		vim.notify("runner: failed to start " .. cmd[1], vim.log.levels.ERROR)
		terminal_job = nil
		return
	end

	-- Insert mode is opt-in; default is Normal mode.
	if startinsert then
		vim.cmd("startinsert")
	end
end

---@param opts? { terminal?: boolean, startinsert?: boolean }
function M.run(opts)
	opts = opts or {}

	local bufnr = vim.api.nvim_get_current_buf()

	-- Allow rerunning while the terminal split is focused.
	if
		opts.terminal
		and vim.bo[bufnr].buftype == "terminal"
		and terminal_source_buf
		and vim.api.nvim_buf_is_valid(terminal_source_buf)
	then
		bufnr = terminal_source_buf
	end

	local ft = vim.bo[bufnr].filetype
	local config = M.runners[ft]

	if not config then
		vim.notify("runner: no runner for filetype '" .. ft .. "'", vim.log.levels.ERROR)
		return
	end

	if opts.terminal then
		return runTerminal(bufnr, config, opts.startinsert == true)
	end

	local cmd = type(config.cmd) == "function" and config.cmd(bufnr) or config.cmd

	local useStdin = config.stdin

	if type(useStdin) == "function" then
		useStdin = useStdin(bufnr)
	end

	local lines, isErr = {}, {}

	---@param flag boolean true for stderr
	local function collector(flag)
		return function(_, data)
			for _, l in ipairs(data or {}) do
				lines[#lines + 1] = l
				isErr[#lines] = flag
			end
		end
	end

	local jobId = vim.fn.jobstart(cmd, {
		stdin = useStdin and "pipe" or "null",
		stdout_buffered = true,
		stderr_buffered = true,
		on_stdout = collector(false),
		on_stderr = collector(true),
		on_exit = function(_, exitCode)
			vim.schedule(function()
				showOutput(config, lines, isErr, exitCode)
			end)
		end,
	})

	if jobId <= 0 then
		vim.notify("runner: failed to start " .. cmd[1], vim.log.levels.ERROR)
		return
	end

	if useStdin then
		local source = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n")

		vim.fn.chansend(jobId, source)
		vim.fn.chanclose(jobId, "stdin")
	end
end

---@param compile string compiler command that reads source from stdin
---@return fun(): string[]
local function compileAndRun(compile)
	return function()
		local out = vim.fn.tempname()
		local script = compile .. ' -o "$1" && "$1"; rc=$?; rm -f "$1"; exit $rc'

		return { "sh", "-c", script, "_", out }
	end
end

-- Find Cargo.toml in the current directory or any parent directory.
---@param bufnr integer
---@return string?
local function findCargoManifest(bufnr)
	local filepath = vim.api.nvim_buf_get_name(bufnr)

	if filepath == "" then
		return nil
	end

	return vim.fs.find("Cargo.toml", {
		path = vim.fn.fnamemodify(filepath, ":h"),
		upward = true,
	})[1]
end

---@param bufnr integer
---@return string[]
local function rustRunner(bufnr)
	local manifest = findCargoManifest(bufnr)

	if manifest then
		return {
			"cargo",
			"run",
			"--quiet",
			"--manifest-path",
			manifest,
		}
	end

	return compileAndRun("rustc --edition 2024 -")()
end

---@param bufnr integer
---@return boolean
local function rustUsesStdin(bufnr)
	return findCargoManifest(bufnr) == nil
end

---@param bufnr integer
---@return string
local function rustCwd(bufnr)
	local manifest = findCargoManifest(bufnr)

	if manifest then
		return vim.fn.fnamemodify(manifest, ":h")
	end

	return defaultCwd(bufnr)
end

---@param bufnr integer
---@return string[]
local function rustTerminalRunner(bufnr)
	local manifest = findCargoManifest(bufnr)

	if manifest then
		return {
			"cargo",
			"run",
			"--quiet",
			"--manifest-path",
			manifest,
		}
	end

	local filepath = vim.api.nvim_buf_get_name(bufnr)

	return {
		"sh",
		"-c",
		"out=$(mktemp) || exit 1; " .. "trap 'rm -f \"$out\"' EXIT; " .. 'rustc --edition 2024 "$1" -o "$out" && "$out"',
		"_",
		filepath,
	}
end

---@param bufnr integer
---@param compiler string
---@param standard? string
---@return string[]
local function compiledFileRunner(bufnr, compiler, standard)
	local filepath = vim.api.nvim_buf_get_name(bufnr)
	local flags = standard and (standard .. " ") or ""

	return {
		"sh",
		"-c",
		"out=$(mktemp) || exit 1; "
			.. "trap 'rm -f \"$out\"' EXIT; "
			.. compiler
			.. " "
			.. flags
			.. '"$1" -o "$out" && "$out"',
		"_",
		filepath,
	}
end

local function shellFileRunner(bufnr, interpreter)
	return { interpreter, vim.api.nvim_buf_get_name(bufnr) }
end

M.register("sh", {
	cmd = { "bash" },
	terminal_cmd = function(bufnr)
		return shellFileRunner(bufnr, "bash")
	end,
	name = "Bash",
})

M.register("bash", {
	cmd = { "bash" },
	terminal_cmd = function(bufnr)
		return shellFileRunner(bufnr, "bash")
	end,
	name = "Bash",
})

M.register("zsh", {
	cmd = { "zsh" },
	terminal_cmd = function(bufnr)
		return shellFileRunner(bufnr, "zsh")
	end,
	name = "Zsh",
})

M.register("python", {
	cmd = { "python3", "-" },
	terminal_cmd = function(bufnr)
		return shellFileRunner(bufnr, "python3")
	end,
	name = "Python",
})

M.register("lua", {
	cmd = { "nvim", "-l", "-" },
	terminal_cmd = function(bufnr)
		return shellFileRunner(bufnr, "lua")
	end,
	name = "Lua",
})

M.register("javascript", {
	cmd = { "node", "-" },
	terminal_cmd = function(bufnr)
		return shellFileRunner(bufnr, "node")
	end,
	name = "Node.js",
})

M.register("typescript", {
	cmd = { "node", "--experimental-strip-types", "-" },
	terminal_cmd = function(bufnr)
		return {
			"node",
			"--experimental-strip-types",
			vim.api.nvim_buf_get_name(bufnr),
		}
	end,
	name = "Node.js TypeScript",
})

M.register("rust", {
	cmd = rustRunner,
	stdin = rustUsesStdin,
	terminal_cmd = rustTerminalRunner,
	terminal_cwd = rustCwd,
	name = "Rust",
})

M.register("c", {
	cmd = compileAndRun("cc -x c -"),
	terminal_cmd = function(bufnr)
		return compiledFileRunner(bufnr, "cc")
	end,
	name = "C",
})

M.register("cpp", {
	cmd = compileAndRun("c++ -std=c++23 -x c++ -"),
	terminal_cmd = function(bufnr)
		return compiledFileRunner(bufnr, "c++", "-std=c++23")
	end,
	name = "C++",
})

return M
