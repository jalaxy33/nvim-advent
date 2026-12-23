-- `mini.icons`  |  Icon provider
--
--  https://github.com/nvim-mini/mini.nvim/blob/main/readmes/mini-icons.md
--

local mini_icons = require('mini.icons')
mini_icons.setup()
mini_icons.mock_nvim_web_devicons() -- apply to plugins like `neo-tree`

-- Color native LSP completion kind text with mini.icons' palette.
require("core.autocmds").lsp_completion_convert = function(item)
  local kind = vim.lsp.protocol.CompletionItemKind[item.kind]
  if not kind or kind == "Color" then
    return {}
  end
  local _, hl, is_default = MiniIcons.get("lsp", kind)
  if is_default then
    return {}
  end
  return { kind_hlgroup = hl }
end
