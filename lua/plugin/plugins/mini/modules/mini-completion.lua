-- `mini.completion`  |  Completion and signature help
--
--  https://github.com/nvim-mini/mini.nvim/blob/main/readmes/mini-completion.md
--

-- early return when disabled
if vim.g.completion_engine ~= "mini" then return end

-- mini.completion has no built-in filepath source; reuse filepaths_ls.
require("plugin.plugins.filepaths-ls").setup()

--- Initialization ---

local mini_completion = require("mini.completion")

mini_completion.setup({})

-- set completion capabilities
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = vim.tbl_deep_extend("force", capabilities,
  mini_completion.get_lsp_capabilities()
)
vim.lsp.config('*', { capabilities = capabilities })
