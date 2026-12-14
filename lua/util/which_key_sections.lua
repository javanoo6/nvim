-- ./lua/util/which_key_sections.lua

local M = {}

M.default_sections = {
  {
    title = "Navigation",
    keys = { "<Space>", "f", "s", "r", "e", "E", "o", "h" },
  },
  {
    title = "Code",
    keys = { "c", "l", "x", "d", "t", "T", "g", "j", "p" },
  },
  {
    title = "UI & Layout",
    keys = { "u", "w", "b", "<Tab>", "-", "|", "S", "q" },
  },
  {
    title = "Git & Tools",
    keys = { "G", "C", "H", "U", ":", "m", "O", "v", "L", "X", "P" },
  },
}

local dw = vim.fn.strdisplaywidth

---@param str string
---@param width number
---@return string
local function fit_text(str, width)
  local w = dw(str)
  if w == width then
    return str
  end
  if w < width then
    return str .. (" "):rep(width - w)
  end
  local out = ""
  local chars = vim.fn.strchars(str)
  for i = 0, chars - 1 do
    local ch = vim.fn.strcharpart(str, i, 1)
    if dw(out .. ch) > math.max(width - 1, 0) then
      break
    end
    out = out .. ch
  end
  local ellipsis = require("which-key.config").icons.ellipsis or "…"
  out = out .. ellipsis
  local rem = width - dw(out)
  if rem > 0 then
    out = out .. (" "):rep(rem)
  end
  return out
end

---@param sections { title: string, keys: string[] }[]
---@return table<string, { section: number, rank: number }>
local function build_index(sections)
  local Util = require("which-key.util")
  local index = {}
  for s_idx, sec in ipairs(sections) do
    for k_idx, key in ipairs(sec.keys) do
      index[Util.norm(key)] = { section = s_idx, rank = k_idx }
    end
  end
  return index
end

---@param items wk.Item[]
---@param sections { title: string, keys: string[] }[]
---@return { title: string, items: wk.Item[] }[]
function M.partition(items, sections)
  local Util = require("which-key.util")
  local View = require("which-key.view")
  local index = build_index(sections)
  local buckets = {}
  for i = 1, #sections do
    buckets[i] = {}
  end
  local extras = {}

  for _, item in ipairs(items) do
    local norm_key = Util.norm(item.raw_key or item.key or "")
    local pos = index[norm_key]
    if pos then
      table.insert(buckets[pos.section], { item = item, rank = pos.rank })
    else
      table.insert(extras, item)
    end
  end

  local active = {}
  for i, sec in ipairs(sections) do
    if #buckets[i] > 0 then
      table.sort(buckets[i], function(a, b)
        return a.rank < b.rank
      end)
      local list = {}
      for _, entry in ipairs(buckets[i]) do
        list[#list + 1] = entry.item
      end
      active[#active + 1] = { title = sec.title, items = list }
    end
  end

  if #extras > 0 then
    View.sort(extras)
    if #active > 0 then
      vim.list_extend(active[#active].items, extras)
    else
      active[1] = { title = "Other", items = extras }
    end
  end

  return active
end

---@param opts? { sections?: { title: string, keys: string[] }[], min_col_width?: number, max_col_width?: number }
function M.setup(opts)
  opts = opts or {}
  local sections = opts.sections or M.default_sections
  local min_col_width = opts.min_col_width or 22
  local max_col_width = opts.max_col_width or 38

  local View = require("which-key.view")
  if View._custom_sections_wrapped then
    return
  end

  local orig_show = View.show
  View._custom_sections_orig_show = orig_show

  View.show = function()
    local Config = require("which-key.config")
    local Layout = require("which-key.layout")
    local State = require("which-key.state")
    local Text = require("which-key.text")
    local Util = require("which-key.util")
    local Win = require("which-key.win")

    local state = State.state
    if not (state and state.show and state.node:is_group()) then
      return orig_show()
    end

    if state.node.plugin or state.node.keys ~= Util.norm("<leader>") then
      return orig_show()
    end

    if state.filter.global == false or state.filter.expand then
      return orig_show()
    end

    local function filter(node)
      local l = state.filter["local"] ~= false
      local g = state.filter.global ~= false
      if not g and not l then
        return false
      end
      if g and l then
        return true
      end
      local is_local = node:is_local()
      return l and is_local or g and not is_local
    end

    local function expand(node)
      if node:is_plugin() or node:can_expand() then
        return false
      end
      if type(Config.expand) == "function" then
        return Config.expand(node)
      end
      local child_count = node:count()
      return child_count > 0 and child_count <= Config.expand
    end

    local items = {}
    for _, node in ipairs(state.node:children()) do
      vim.list_extend(items, View.expand(state.node, node, expand, filter))
    end

    local active = M.partition(items, sections)
    if #active == 0 then
      return orig_show()
    end

    local cols = {
      { key = "key", hl = "WhichKey", align = "right" },
      { key = "sep", hl = "WhichKeySeparator", default = Config.icons.separator },
      { key = "icon", padding = { 0, 0 } },
      { key = "desc", width = math.huge },
    }

    local win_opts = Win.defaults(Config.win)
    local has_border = win_opts.border and win_opts.border ~= "none"
    local bw = has_border and 2 or 0
    local container_width = Layout.dim(vim.o.columns, vim.o.columns, win_opts.width) - bw
    local pad_x = Config.win.padding[2] or 2
    local sep_str = " │ "
    local div_sep_str = " ┼ "
    local sep_width = dw(sep_str)

    local inner_budget = container_width - pad_x * 2 - (#active - 1) * sep_width
    if inner_budget < #active * min_col_width then
      return orig_show()
    end

    local tables = {}
    local col_widths = {}
    local total_wanted = 0
    local max_rows = 0

    for i, sec in ipairs(active) do
      local t = Layout.new({ cols = cols, rows = sec.items })
      local _, _, natural_w = t:cells()
      local w = math.max(natural_w, dw(sec.title), min_col_width)
      w = math.min(w, max_col_width)
      tables[i] = t
      col_widths[i] = w
      total_wanted = total_wanted + w
      max_rows = math.max(max_rows, #sec.items)
    end

    if total_wanted > inner_budget then
      local excess = total_wanted - inner_budget
      while excess > 0 do
        local shrunk = false
        for i = 1, #col_widths do
          if col_widths[i] > min_col_width and excess > 0 then
            col_widths[i] = col_widths[i] - 1
            excess = excess - 1
            shrunk = true
          end
        end
        if not shrunk then
          return orig_show()
        end
      end
    end

    local laid_out = {}
    for i, t in ipairs(tables) do
      laid_out[i] = t:layout({ width = col_widths[i] })
    end

    local text = Text.new()
    for _ = 1, (Config.win.padding[1] or 1) + 1 do
      text:nl()
    end

    local pad_str = (" "):rep(pad_x)

    -- Header row
    text:append(pad_str)
    for i, sec in ipairs(active) do
      if i > 1 then
        text:append(sep_str, "WhichKeyBorder")
      end
      text:append(fit_text(sec.title, col_widths[i]), "WhichKeyTitle")
    end
    text:append(pad_str)
    text:nl()

    -- Divider row
    text:append(pad_str)
    for i = 1, #active do
      if i > 1 then
        text:append(div_sep_str, "WhichKeyBorder")
      end
      text:append(("─"):rep(col_widths[i]), "WhichKeyBorder")
    end
    text:append(pad_str)
    text:nl()

    -- Item rows
    for r = 1, max_rows do
      text:append(pad_str)
      for i, sec in ipairs(active) do
        if i > 1 then
          text:append(sep_str, "WhichKeyBorder")
        end
        local item = sec.items[r]
        local row = laid_out[i][r]
        if item and row then
          local used = 0
          for c, col in ipairs(row) do
            local hl = col.hl
            if cols[c].key == "desc" then
              hl = item.group and "WhichKeyGroup" or "WhichKeyDesc"
            elseif cols[c].key == "icon" then
              hl = item.icon_hl
            end
            text:append(col.value, hl)
            used = used + dw(col.value)
          end
          if used < col_widths[i] then
            text:append((" "):rep(col_widths[i] - used))
          end
        else
          text:append((" "):rep(col_widths[i]))
        end
      end
      text:append(pad_str)
      text:nl()
    end
    text:trim()

    for _ = 1, (Config.win.padding[1] or 1) do
      text:nl()
    end

    local show_keys = Config.show_keys
    if has_border then
      if win_opts.title == true then
        win_opts.title = View.trail(state.node, { title = true })
        show_keys = false
      end
      if win_opts.footer == true then
        win_opts.footer = View.trail(state.node, { title = true })
        show_keys = false
      end
      if not win_opts.title then
        win_opts.title = ""
        win_opts.title_pos = nil
      end
      if not win_opts.footer then
        win_opts.footer = ""
        win_opts.footer_pos = nil
      end
    else
      win_opts.footer = nil
      win_opts.footer_pos = nil
      win_opts.title = nil
      win_opts.title_pos = nil
    end

    win_opts.width = Layout.dim(text:width() + bw, vim.o.columns, win_opts.width)
    win_opts.height = Layout.dim(text:height() + bw, vim.o.lines, win_opts.height)

    if Config.show_help then
      win_opts.height = win_opts.height + 1
    end

    win_opts.col = Layout.dim(win_opts.col, vim.o.columns - win_opts.width)
    win_opts.row = Layout.dim(win_opts.row, vim.o.lines - win_opts.height - vim.o.cmdheight)

    win_opts.width = win_opts.width - bw
    win_opts.height = win_opts.height - bw
    View.check_overlap(win_opts)

    View.view = View.view or Win.new(win_opts)
    View.view:show(win_opts)

    if Config.show_help or show_keys then
      text:nl()
      local footer = Text.new()
      if show_keys then
        footer:append(" ")
        for _, segment in ipairs(View.trail(state.node) or {}) do
          footer:append(segment[1], segment[2])
        end
      end
      if Config.show_help then
        local keys = {
          { key = "<esc>", desc = "close" },
        }
        if state.node.parent then
          keys[#keys + 1] = { key = "<bs>", desc = "back" }
        end
        if win_opts.height < text:height() then
          keys[#keys + 1] = { key = Config.keys.scroll_down .. "/" .. Config.keys.scroll_up, desc = "scroll" }
        end
        local help = Text.new()
        for k, key in ipairs(keys) do
          help:append(View.replace("key", Util.norm(key.key)), "WhichKey"):append(" " .. key.desc, "WhichKeySeparator")
          if k < #keys then
            help:append("  ")
          end
        end
        local col = footer:col({ display = true })
        local ws = string.rep(" ", math.max(0, math.floor((win_opts.width - help:width()) / 2) - col))
        footer:append(ws)
        footer:append(help._lines[1])
      end
      footer:trim()
      View.footer = View.footer or Win.new()
      View.footer:show({
        relative = "win",
        win = View.view.win,
        col = 0,
        row = win_opts.height - 1,
        width = win_opts.width,
        height = 1,
        zindex = View.view.opts.zindex + 1,
        border = "none",
      })
      footer:render(View.footer.buf)
    end

    text:render(View.view.buf)
    vim.api.nvim_win_call(View.view.win, function()
      vim.fn.winrestview({ topline = 1 })
    end)
    vim.cmd.redraw()
  end

  View._custom_sections_wrapped = true
end

return M
