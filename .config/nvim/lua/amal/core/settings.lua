-- settings.lua

-- global variables
_G.diagnostics_enabled = true -- diagnostics enabled by default
vim.diagnostic.enable(true) -- keep native diagnostic state in sync with the flag

-- indentation
vim.opt.autoindent = true
vim.opt.smartindent = true
vim.opt.smarttab = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true

-- tabline
vim.opt.showtabline = 1

-- confirmation dialogs
vim.o.confirm = false

-- clipboard
vim.opt.clipboard = "unnamedplus"
-- vim.cmd("set paste") -- deprecated (disables a bunch of features)

-- status bar and display
vim.opt.conceallevel = 0
vim.opt.cmdheight = 0
vim.opt.laststatus = 3

-- split screen config (only splits to right and bottom sides)
vim.opt.splitright = true
vim.opt.splitbelow = true

-- netrw config
vim.g.netrw_banner = 0 -- disable the help banner in netrw
vim.g.netrw_mouse = 2 -- enable netrw mouse support
vim.g.netrw_liststyle = 3 -- tree view
vim.g.netrw_winsize = 17 -- reduce the left split width
vim.g.netrw_browse_split = 0 -- open files in the previous window
vim.g.netrw_altfile = 1 -- keep the alternate file correct
-- vim.g.loaded_netrw = 1 -- disable netrw
-- vim.g.loaded_netrwPlugin = 1 -- disable netrw plugin

-- spell
-- vim.cmd("set spell")
-- vim.cmd("set spelllang=en")
vim.opt.spelllang = { "en_us" }

-- undo and history
vim.opt.swapfile = false
vim.opt.backup = false
-- vim.opt.undodir = os.getenv("HOME") .. "/.vim/undodir"
vim.opt.undofile = true

-- general options
vim.o.guifont = "JetBrainsMono Nerd Font:h11" -- sets the default GUI font and height
vim.opt.autoread = true -- checks for file changes made outside Neovim
-- vim.opt.statuscolumn = "%s %l %r " -- relative line numbers
vim.opt.statuscolumn = "%!v:lua.require'snacks.statuscolumn'.get()"
vim.opt.number = true -- show absolute line numbers
vim.opt.relativenumber = true -- show relative line numbers
vim.opt.wrap = false -- disable line wrapping
-- vim.opt_local.linebreak = true -- wrap at word boundaries instead of mid-word
vim.opt.fileformat = "unix" -- use Unix line endings
vim.opt.showmode = false -- hide the current mode display
vim.o.termguicolors = true -- enable 24-bit terminal colors
vim.o.completeopt = "menuone,noselect" -- have a better completion experience
vim.opt.cursorline = true -- highlight the current line
vim.opt.ignorecase = true -- ignore case in search patterns
vim.opt.smartcase = true -- make searches case-sensitive when uppercase is used
vim.opt.numberwidth = 4 -- set number column width to 4 {default 4}
vim.opt.sidescrolloff = 8 -- keep eight columns of horizontal context
vim.opt.fillchars = { eob = " " } -- hide the end-of-buffer marker (~)
vim.opt.signcolumn = "yes" -- prevent sign column jumps when diagnostics appear
vim.o.winborder = "single" -- set default floating window borders

-- cursor setup
vim.opt.guicursor = table.concat({
	"n-v-c-sm:block-Cursor",
	"i-ci-ve:block-iCursor",
	"r-cr-o:block-Cursor",
}, ",")

-- timeout and update config
vim.opt.timeoutlen = 300 -- time to wait for a mapped sequence to complete (in milliseconds)
vim.opt.updatetime = 250 -- controls CursorHold event frequency

-- external programs
vim.opt.grepprg = "rg --vimgrep"
vim.opt.grepformat = "%f:%l:%c:%m"

-- terminal config -- wtf was i even thinking?!
-- vim.g.floaterm_width = 0.7
-- vim.g.floaterm_height = 0.8
-- vim.g.floaterm_position = "center"
-- vim.g.floaterm_title = ""

-- builtin plugins
-- vim.cmd("packadd nvim.undotree")
-- vim.keymap.set("n", "<leader>u", require("undotree").open)
