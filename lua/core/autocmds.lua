-- core/autocmds.lua
--
-- You could change editor behavior by creating auto commands.
--

-- Define autocmd group
local augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- Optional hooks for plugin-specific behavior; plugins may set these.
local M = { lsp_completion_convert = nil }


-- ===================================
-- Define autocmds
-- ===================================


-- Highlight when yanking (copying) or putting text
--   Try it with `yap` in normal mode
--   See `:help vim.hl.hl_op()`
vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  desc = "Highlight when yanking or putting text",
  group = augroup,
  callback = function()
    vim.hl.hl_op()
  end,
})


-- Return to last cursor position
vim.api.nvim_create_autocmd("BufReadPost", {
  desc = "Restore last cursor position",
  group = augroup,
  callback = function()
    -- except in diff mode
    if vim.o.diff then
      return
    end

    local last_pos = vim.api.nvim_buf_get_mark(0, '"') -- {line, col}
    local last_line = vim.api.nvim_buf_line_count(0)

    local row = last_pos[1]
    if row < 1 or row > last_line then
      return
    end

    pcall(vim.api.nvim_win_set_cursor, 0, last_pos)
  end,
})


-- Auto-trigger LSP completion & Conditional format-on-write
vim.api.nvim_create_autocmd('LspAttach', {
  group = augroup,
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if not client then return end -- early return when no client exist

    -- if client:supports_method('textDocument/implementation') then
    --   -- Create a keymap for vim.lsp.buf.implementation ...
    -- end

    -- Enable auto-completion. Note: Use CTRL-Y to select an item. |complete_CTRL-Y|
    if vim.g.native_autocomplete -- only set this when using native autocomplete
        and client:supports_method('textDocument/completion') then
      -- Optional: trigger autocompletion on EVERY keypress. May be slow!
      -- local chars = {}; for i = 32, 126 do table.insert(chars, string.char(i)) end
      -- client.server_capabilities.completionProvider.triggerCharacters = chars
      if vim.fn.exists('&autocomplete') ~= 1 then return end -- skip if option is unavailable
      vim.lsp.completion.enable(true, client.id, ev.buf, {
        autotrigger = true,
        convert = M.lsp_completion_convert,
      })
    end

    -- Auto-format ("lint") on save.
    -- This is the fallback for when conform is not loaded; conform handles
    -- formatting (with its own LSP fallback) when it is available.
    if vim.g.format_on_save
        and not client:supports_method('textDocument/willSaveWaitUntil')
        and client:supports_method('textDocument/formatting') then
      vim.api.nvim_create_autocmd('BufWritePre', {
        group = augroup,
        buf = ev.buf,
        callback = function()
          if package.loaded["conform"] then return end
          vim.lsp.buf.format({ bufnr = ev.buf, id = client.id, timeout_ms = 1000 })
        end,
      })
    end
  end,
})


-- Auto signature help (native autocomplete does not provide it).
if vim.g.native_autocomplete then
  local sig_group = vim.api.nvim_create_augroup("UserAutoSignature", { clear = true })
  local sig_timer = vim.uv.new_timer()
  local sig_ns = vim.api.nvim_create_namespace("UserAutoSignature")
  local sig_seq = 0
  local sig_last = { text = nil, buf = nil }
  local sig_cancel = nil

  local function signature_clients()
    local res = {}
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
      if client.server_capabilities.signatureHelpProvider then
        table.insert(res, client)
      end
    end
    return res
  end

  local function signature_window()
    local win = vim.b[0].lsp_floating_preview
    if win ~= nil
        and vim.api.nvim_win_is_valid(win)
        and vim.w[win]["textDocument/signatureHelp"] ~= nil then
      return win
    end
  end

  local function close_signature_window()
    local win = signature_window()
    if win then
      vim.api.nvim_win_close(win, true)
    end
    sig_last = { text = nil, buf = nil }
  end

  local function trigger_char_pressed()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local char = vim.fn.matchstr(vim.api.nvim_get_current_line():sub(1, col), ".$")
    if char == "" then
      return false
    end
    for _, client in ipairs(signature_clients()) do
      local triggers = vim.tbl_get(client.server_capabilities, "signatureHelpProvider", "triggerCharacters")
      if triggers and vim.tbl_contains(triggers, char) then
        return true
      end
    end
    return false
  end

  local function show_signature(result, client)
    local triggers = vim.tbl_get(client.server_capabilities, "signatureHelpProvider", "triggerCharacters")
    local lines, hl = vim.lsp.util.convert_signature_help_to_markdown_lines(result, vim.bo.filetype, triggers)
    if not lines or #lines == 0 then
      close_signature_window()
      return
    end

    local win = signature_window()
    local text = table.concat(lines, "\n")
    local buf = win and vim.api.nvim_win_get_buf(win)
    local same = win ~= nil and sig_last.text == text and sig_last.buf == buf
    if not same then
      buf = vim.lsp.util.open_floating_preview(lines, "markdown", {
        focus = false,
        focus_id = "textDocument/signatureHelp",
        close_events = { "InsertLeave", "BufLeave", "BufHidden" },
      })
      sig_last = { text = text, buf = buf }
    end
    if hl then
      vim.api.nvim_buf_clear_namespace(buf, sig_ns, 0, -1)
      vim.hl.range(buf, sig_ns, "LspSignatureActiveParameter", { hl[1], hl[2] }, { hl[3], hl[4] })
    end
  end

  local function update_signature()
    if vim.fn.mode() ~= "i" or #signature_clients() == 0 then
      return
    end
    if not signature_window() and not trigger_char_pressed() then
      return
    end

    local bufnr = vim.api.nvim_get_current_buf()
    local win = vim.api.nvim_get_current_win()
    sig_seq = sig_seq + 1
    local seq = sig_seq
    if sig_cancel then
      sig_cancel()
      sig_cancel = nil
    end
    sig_cancel = vim.lsp.buf_request_all(0, "textDocument/signatureHelp", function(client)
      return vim.lsp.util.make_position_params(win, client.offset_encoding)
    end, function(results)
      if seq ~= sig_seq or vim.api.nvim_get_current_buf() ~= bufnr or vim.fn.mode() ~= "i" then
        return
      end
      local chosen_client, chosen_result
      for client_id, r in pairs(results) do
        local result = r.result
        local client = vim.lsp.get_client_by_id(client_id)
        if client and result and result.signatures and result.signatures[1] then
          chosen_client, chosen_result = client, result
          break
        end
      end
      if not chosen_client or not chosen_result then
        close_signature_window()
        return
      end
      show_signature(chosen_result, chosen_client)
    end)
  end

  vim.api.nvim_create_autocmd("CursorMovedI", {
    group = sig_group,
    desc = "Auto show LSP signature help",
    callback = function()
      sig_timer:stop()
      sig_timer:start(50, 0, vim.schedule_wrap(update_signature))
    end,
  })
  vim.api.nvim_create_autocmd("InsertLeave", {
    group = sig_group,
    desc = "Stop pending signature help",
    callback = function()
      sig_timer:stop()
      sig_seq = sig_seq + 1
      sig_cancel = nil
    end,
  })
end

-- fcitx5
local fcitx_st = ""
vim.api.nvim_create_autocmd("InsertLeave",
  {
    callback = function()
      fcitx_st = vim.fn.system("fcitx5-remote"); vim.fn.jobstart("fcitx5-remote -c")
    end
  })
vim.api.nvim_create_autocmd("InsertEnter",
  { callback = function() if fcitx_st:match("2") then vim.fn.jobstart("fcitx5-remote -o") end end })
vim.api.nvim_create_autocmd("VimEnter", { callback = function() vim.fn.jobstart("fcitx5-remote -c") end })

return M
