-- Run after the built-in Markdown ftplugin so its undo script is preserved.

-- Markdown specific settings
vim.opt_local.wrap = require("util.preferences").option_value("wrap") -- Wrap text
vim.opt_local.breakindent = true -- Match indent on line break
vim.opt_local.linebreak = true -- Line break on whole words

-- Spell check
vim.opt_local.spelllang = "en_us"
vim.opt_local.spell = require("util.preferences").option_value("spell")

local undo = "setlocal wrap< breakindent< linebreak< spelllang< spell<"
vim.b.undo_ftplugin = vim.b.undo_ftplugin and (vim.b.undo_ftplugin .. " | " .. undo) or undo

local function heading_slug(text)
  text = text:gsub("%s+#+%s*$", ""):gsub("%[([^%]]+)%]%([^)]*%)", "%1")
  return vim.fn
    .tolower(vim.trim(text))
    :gsub("[%p]", function(char)
      return (char == "-" or char == "_") and char or ""
    end)
    :gsub("%s", "-")
end

local function heading_line(fragment)
  fragment = vim.uri_decode(fragment)
  local used = {}
  local fence, previous
  for index, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local indent, marker, rest = line:match("^( *)([`~]+)(.*)$")
    if indent and #indent <= 3 and #marker >= 3 and marker == marker:sub(1, 1):rep(#marker) then
      if not fence then
        fence = marker
      elseif marker:sub(1, #fence) == fence and rest:match("^%s*$") then
        fence = nil
      end
      previous = nil
    elseif not fence then
      local hashes, title = line:match("^ ? ? ?(#+)%s+(.+)$")
      local text = hashes and #hashes <= 6 and title or nil
      local row = index
      if not text and previous and (line:match("^ ? ? ?=+%s*$") or line:match("^ ? ? ?%-+%s*$")) then
        text, row = previous, index - 1
      end
      if text then
        local base = heading_slug(text)
        local slug, suffix = base, 0
        while used[slug] do
          suffix = suffix + 1
          slug = base .. "-" .. suffix
        end
        if slug == fragment then
          return row
        end
        used[slug] = true
      end
      previous = not text and line:match("^ ? ? ?(%S.*)$") or nil
    end
  end
end

local function follow_md_link()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local pos = 1
  while true do
    local ls, le, url = line:find("%[[^%]]*%]%((.-)%)", pos)
    if not ls then
      break
    end
    if col >= ls and col <= le then
      local fragment = url:match("^#([^%s]+)")
      local row = fragment and heading_line(fragment)
      if row then
        vim.api.nvim_win_set_cursor(0, { row, 0 })
        vim.cmd("normal! zz")
      end
      return
    end
    pos = ls + 1
  end
end

-- Obsidian replaces this fallback on BufEnter for buffers inside its vault.
vim.keymap.set("n", "<CR>", follow_md_link, { buffer = true, desc = "Follow markdown link" })
vim.b.undo_ftplugin = vim.b.undo_ftplugin
  .. [[ | execute "lua if vim.fn.maparg('<CR>', 'n', false, true).desc == 'Follow markdown link' then vim.keymap.del('n', '<CR>', { buffer = 0 }) end"]]
