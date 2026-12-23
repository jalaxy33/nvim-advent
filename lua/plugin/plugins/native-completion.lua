-- Native Neovim completion engine.
--
-- Native `'autocomplete'` has no built-in filepath source; reuse filepaths_ls.

if vim.g.completion_engine ~= "native" then return end

require("plugin.plugins.filepaths-ls").setup()
