-- `SchemaStore.nvim` using vim.pack
--
-- JSON Schema catalog for jsonls and yamlls, so common config files
-- (package.json, biome.json, ...) are validated without manual fileMatch.
--
-- https://github.com/b0o/SchemaStore.nvim
--

--- Add Pack ---
local get_repo = require("plugin.utils.pack-helper").get_repo

vim.pack.add({
  get_repo("b0o/SchemaStore.nvim"),
})
