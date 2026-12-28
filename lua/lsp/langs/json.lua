-- configs for `json` and `jsonc` (.json, .jsonc)
--
-- LSP provided by [vscode-json-language-server](https://github.com/hrsh7th/vscode-langservers-extracted)
-- Install it globally, or install by mason `:MasonInstall json-lsp`
--
-- Gives JSON Schema validation and completion. Schemas are associated by the
-- document's `$schema` property or by `settings.json.schemas`; common filenames
-- (package.json, biome.json, ...) come from `SchemaStore.nvim`.
--
-- Formatting stays with conform (biome), so disable the LSP formatter.
--


-- Config LSP
vim.lsp.config('jsonls', {
  init_options = {
    provideFormatter = false,
  },
  settings = {
    json = {
      validate = { enable = true },
      schemas = require('schemastore').json.schemas(),
    },
  },
})


-- Enable LSP
vim.lsp.enable('jsonls')
