-- core/options.lua
--
-- Options & Custom Global variables
--


-- ===================================
-- Custom Global Varables
-- ===================================

vim.g.format_on_save = false
vim.g.completion_engine = "native"   -- "native" or "mini"; other values disable both
vim.g.filepath_completion = true     -- set false to disable engine-declared path completion
vim.g.mason_lsp_autoenable = false   -- auto-enable Mason installed LSP (for debugging)
vim.g.treesitter_autoinstall = false -- auto-install tree-sitter-cli
vim.g.unix_shell = vim.env.SHELL     -- shell to use on linux/macos
vim.g.win_shell = "pwsh"             -- shell to use on windows
vim.g.github_url = "https://gh-proxy.org/https://github.com/"

if vim.g.github_url:sub(-1) ~= "/" then
  -- ensure end with '/'
  vim.g.github_url = vim.g.github_url .. "/"
end


-- ===================================
-- Helper Functions
-- ===================================

local function is_os_unix()
  return vim.fn.has("unix") == 1
end

local function is_os_windows()
  return vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1
end

local function command_exists(cmd)
  return cmd ~= nil and vim.fn.executable(cmd) == 1
end


-- ===================================
-- Options
-- ===================================

vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.cursorline = true
vim.opt.scrolloff = 8                   -- keep % lines above/below cursor
vim.opt.scrolloffpad = 1                -- allow centering cursor at end of file
vim.opt.sidescrolloff = 8               -- keep % lines left/right of cursor
vim.opt.showmatch = true                -- hightlights matching brackets
vim.opt.signcolumn = "yes"              -- show diagnostic on the left of linenumber

vim.opt.mouse = "a"                     -- enable mouse support
vim.opt.clipboard:append("unnamedplus") -- use system clipboard

vim.opt.tabstop = 2                     -- tabwidth
vim.opt.shiftwidth = 2                  -- indent width
vim.opt.softtabstop = 2
vim.opt.expandtab = true                -- use spaces instead of tabs
vim.opt.smarttab = true
vim.opt.smartindent = true              -- smart auto indent
vim.opt.autoindent = true

vim.opt.ignorecase = true                      -- case insensitive search
vim.opt.smartcase = true                       -- case sensitive if uppercase in string
vim.opt.hlsearch = true                        -- highlight search matches
vim.opt.incsearch = true                       -- show matches as you type
vim.opt.isfname:append("@-@")                  -- allows - in filename

vim.opt.pumheight = 10                         -- popup menu height
vim.opt.pumblend = 10                          -- popup menu transparent
vim.opt.pumborder = 'rounded'                  -- set popup menu border style
vim.opt.completeopt = "menuone,noselect,fuzzy" -- completion behaviors
vim.opt.winblend = 5                           -- floating window transparency
vim.opt.synmaxcol = 400                        -- syntax highlightlighting limit
vim.opt.laststatus = 3                         -- allow full statusline

vim.opt.cmdheight = 1                          -- command line height. 0 means only show command line when necessary
vim.opt.shortmess:append("c")                  -- keep command line clean by hiding completion messages
vim.opt.shortmess:append("u")                  -- silence undo/redo messages

vim.opt.backup = false                         -- do not create a backup file
vim.opt.writebackup = false                    -- do not write to a backup file
vim.opt.swapfile = false                       -- do not create a swapfile
vim.opt.undodir = vim.fn.stdpath("data") .. "/undodir"
vim.opt.undofile = true                        -- do create a undo file
vim.opt.autoread = true                        -- auto-reload changes if outside of neovim
vim.opt.autowrite = false                      -- do not auto-save

vim.opt.updatetime = 300                       -- faster completion
vim.opt.timeoutlen = 1000                      -- timeout duration
vim.opt.ttimeoutlen = 0                        -- key code timeout
vim.opt.redrawtime = 10000                     -- increase neovim redraw tolerance
vim.opt.maxmempattern = 20000                  -- increase max memory

vim.opt.splitbelow = true                      -- :vsplit new window to below
--vim.opt.splitright = true  -- :split new window to right

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevel = 99   -- default foldlevel (99 - unfold all)
vim.opt.foldlevelstart = 99
vim.opt.foldcolumn = "0" -- disable extra fold-column
vim.opt.foldtext = "v:lua.CustomFoldText()"

-- Custom fold text: show first line + folded line count
function _G.CustomFoldText()
  local line = vim.fn.getline(vim.v.foldstart)
  local count = vim.v.foldend - vim.v.foldstart + 1
  return string.format("%s   %d lines", line, count)
end

-- ===================================
-- Conditional Options
-- ===================================

-- native autocomplete
if vim.g.completion_engine == "native" then
  vim.opt.autocomplete = true                   -- enable built-in autocomplete, press <C-e> to exit
  vim.opt.complete:append('o')                  -- integrate completion with LSP
  vim.opt.complete:remove('t')                  -- tags source causes visible lags
  vim.opt.completeopt:append('popup,preselect') -- item info preview and LSP preselect
end


-- set terminal shell
if is_os_unix() and command_exists(vim.g.unix_shell) then
  vim.o.shell = vim.g.unix_shell
elseif is_os_windows() and command_exists(vim.g.win_shell) then
  vim.o.shell = vim.g.win_shell
end


-- sync remote clipboard
if vim.env.SSH_TTY then
  local function paste()
    return vim.split(vim.fn.getreg(""), "\n")
  end

  vim.g.clipboard = {
    name = "OSC 52",
    copy = {
      ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
      ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
    },
    paste = {
      ["+"] = paste,
      ["*"] = paste,
    },
  }
end
