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


--- Markdown frontmatter ---
-- live-preview.nvim's bundled markdown-it has no YAML frontmatter support, so
-- the delimiters render as <hr> and the YAML as body text. Render it as the
-- key/value table GitHub shows on both initial page loads and live updates;
-- padding newlines to the original count keeps scroll sync aligned.

local html_escapes = {
  ["&"] = "&amp;",
  ["<"] = "&lt;",
  [">"] = "&gt;",
  ['"'] = "&quot;",
  ["'"] = "&#39;",
}

local function escape_html(text)
  return (text:gsub("[&<>\"']", html_escapes))
end

local function format_frontmatter_value(lines)
  local first = lines[1] or ""
  local indicator = first:match("^([>|][%-+%d]*)$")
  if indicator then
    first = ""
  end
  if (first:sub(1, 1) == '"' and first:sub(-1) == '"') or (first:sub(1, 1) == "'" and first:sub(-1) == "'") then
    first = first:sub(2, -2)
  end

  local parts = {}
  if first ~= "" then
    table.insert(parts, escape_html(first))
  end
  local sep = indicator and indicator:sub(1, 1) == ">" and " " or "<br>"
  for i = 2, #lines do
    table.insert(parts, escape_html(lines[i]))
  end
  return table.concat(parts, sep)
end

local function build_frontmatter_table(lines)
  local entries = {}
  local current
  for _, line in ipairs(lines) do
    local key, value = line:match("^([^%s#][^:]*):[ \t]*(.*)$")
    if key then
      current = { key = vim.trim(key), values = { value } }
      table.insert(entries, current)
    elseif current then
      local trimmed = vim.trim(line)
      if trimmed ~= "" and trimmed:sub(1, 1) ~= "#" then
        table.insert(current.values, trimmed)
      end
    end
  end

  if #entries == 0 then
    local raw = table.concat(lines, "\n")
    if raw == "" then
      return ""
    end
    return "<pre><code class=\"language-yaml\">" .. escape_html(raw):gsub("\n", "<br>") .. "</code></pre>"
  end

  local rows = {}
  for _, entry in ipairs(entries) do
    table.insert(
      rows,
      '<tr><th style="text-align:left">'
      .. escape_html(entry.key)
      .. "</th><td>"
      .. format_frontmatter_value(entry.values)
      .. "</td></tr>"
    )
  end
  return '<table class="source-line" data-source-line="1"><tbody>' .. table.concat(rows) .. "</tbody></table>"
end

local function render_frontmatter(text)
  local prefix = text:sub(1, 3) == "\239\187\191" and "\239\187\191" or ""
  local body = text:sub(#prefix + 1)
  local first_end = body:find("\n", 1, true)
  if not first_end then
    return text
  end
  if not body:sub(1, first_end - 1):gsub("\r$", ""):match("^%-%-%-[ \t]*$") then
    return text
  end

  local pos = first_end + 1
  while true do
    local e = body:find("\n", pos, true)
    local content = body:sub(pos, e and e - 1 or #body):gsub("\r$", "")
    if content:match("^%-%-%-[ \t]*$") or content:match("^%.%.%.[ \t]*$") then
      local inner = body:sub(first_end + 1, pos - 1)
      local lines = {}
      for line in inner:gmatch("([^\n]*)\n") do
        table.insert(lines, (line:gsub("\r$", "")))
      end

      local consumed = body:sub(1, e or #body)
      local newlines = select(2, consumed:gsub("\n", ""))
      local rest = body:sub(e and e + 1 or #body + 1)
      return prefix .. build_frontmatter_table(lines) .. string.rep("\n", newlines) .. rest
    end
    if not e then
      return text
    end
    pos = e + 1
  end
end

local template = require("livepreview.template")
local websocket = require("livepreview.server.websocket")

local orig_md2html = template.md2html
template.md2html = function(md)
  return orig_md2html(render_frontmatter(md))
end

local orig_send_json = websocket.send_json
websocket.send_json = function(client, message)
  if
      message.type == "update"
      and message.content
      and message.filepath
      and livepreview_utils.supported_filetype(message.filepath) == "markdown"
  then
    message.content = render_frontmatter(message.content)
  end
  return orig_send_json(client, message)
end


--- Keymaps ---

vim.keymap.set('n', "<leader>pp", "<cmd>LivePreview pick<CR>", { desc = "Live Preview" })
vim.keymap.set('n', "<leader>px", "<cmd>LivePreview close<CR>", { desc = "Live Preview: close" })
