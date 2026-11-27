-- `live-preview` using vim.pack
--
-- View Markdown, HTML, SVG and more in web browser with live updates.
--
-- https://github.com/brianhuster/live-preview.nvim
--
-- One of the following picker plugins is needed: `telescope.nvim`, `fzf-lua`, `mini.pick`, `snacks.nvim`
--
-- New Commands:
--    :LivePreview
--

--- Add Pack ---
local get_repo = require("plugin.utils.pack-helper").get_repo

vim.pack.add({
  get_repo("brianhuster/live-preview.nvim")
})

--- Setup ---

-- `include_gitignored`: list files excluded by `.gitignore` in `:LivePreview pick`.
-- To list them once without changing this default:
--   :lua require("livepreview.config").config.include_gitignored = true
local opts = {
  include_gitignored = false,
}
require("live-preview").setup(opts)

--- Picker candidate list ---
-- `:LivePreview pick` lists files with `vim.fs.find`, which ignores `.gitignore`.
-- Inside a git repo, list candidates from `git ls-files` instead, unless
-- `include_gitignored` is set.

local livepreview_config = require("livepreview.config")
local livepreview_utils = require("livepreview.utils")
local list_supported_files = livepreview_utils.list_supported_files

livepreview_utils.list_supported_files = function(directory)
  if livepreview_config.config.include_gitignored then
    return list_supported_files(directory)
  end

  local root = vim.fs.root(directory, ".git")
  if not root then
    return list_supported_files(directory)
  end

  local git = vim.system({ "git", "-C", root, "ls-files", "-z", "--cached", "--others", "--exclude-standard" }):wait()
  if git.code ~= 0 then
    return list_supported_files(directory)
  end

  directory = vim.fs.normalize(vim.fn.fnamemodify(directory, ":p"))
  local files = {}
  for path in git.stdout:gmatch("[^%z]+") do
    local absolute = vim.fs.normalize(vim.fs.joinpath(root, path))
    local relative = vim.fs.relpath(directory, absolute)
    if relative and livepreview_utils.supported_filetype(absolute) then
      table.insert(files, relative)
    end
  end
  return files
end


--- Keymaps ---

vim.keymap.set('n', "<leader>pp", "<cmd>LivePreview pick<CR>", { desc = "Live Preview" })
vim.keymap.set('n', "<leader>px", "<cmd>LivePreview close<CR>", { desc = "Live Preview: close" })
