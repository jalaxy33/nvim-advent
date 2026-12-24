-- Shared filepath completion LSP server (lsp/filepaths_ls.lua, patched
-- upstream filepaths_ls.nvim). Completion engines that do not have a
-- built-in filepath source call `setup()` explicitly.
--

local M = {}
local configured = false

--- Setup filepath completion LSP server
function M.setup()
  if configured or vim.g.filepath_completion == false then return end
  configured = true

  vim.lsp.config("filepaths_ls", {
    settings = {
      insert_dir_trailing_slash = true, -- keep `/` so the next level starts right away
      sort = "dir_first",
      max_items = 200,                  -- `pumheight` is 8, 1000 items is waste
    },
  })
  vim.lsp.enable("filepaths_ls")
end

return M
