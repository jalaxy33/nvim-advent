-- `grug-far.nvim` using vim.pack
--
-- Find and replace across files, powered by `rg` or `ast-grep`.
--
-- https://github.com/MagicDuck/grug-far.nvim
--
--  New commands:
--    `:GrugFar`
--    `:GrugFarWithin`
--
--  Inside a grug-far buffer, actions live on `<localleader>` (`,` here).
--  Press `g?` to list them.
--

--- Add Pack ---
local get_repo = require("plugin.utils.pack-helper").get_repo

vim.pack.add({
  get_repo("MagicDuck/grug-far.nvim"),
})

--- Setup ---
require("grug-far").setup({
  -- default is 'vsplit', which puts the panel left of the current window
  windowCreationCommand = "rightbelow vsplit",
})

--- Keymaps ---
local GrugFar = require("grug-far")

vim.keymap.set("n", "<leader>sr", function() GrugFar.open() end, { desc = "Search & Replace (project)" })
vim.keymap.set("x", "<leader>sr", function() GrugFar.with_visual_selection() end, { desc = "Search & Replace (selection)" })
