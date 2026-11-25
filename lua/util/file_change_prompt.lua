local M = {}

local reasons = {
  changed = "The file changed on disk.",
  conflict = "The file changed on disk and you have unsaved edits.",
  mode = "The file permissions changed on disk.",
}

local choices = {
  o = "",
  l = "reload",
  a = "edit",
  [vim.keycode("<CR>")] = "",
  [vim.keycode("<Esc>")] = "",
  [vim.keycode("<C-c>")] = "",
}

local function prompt(reason, file)
  local lines = {
    reason,
    vim.fn.strtrans(vim.fn.fnamemodify(file, ":~:.")),
    "",
    "O / Щ   Keep the buffer, including unsaved edits.",
    "L / Д   Reload from disk and discard unsaved edits.",
    "A / Ф   Reload as above and re-detect file options.",
    "",
    "Enter or Esc also keeps the buffer.",
  }

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  -- FileChangedShell cannot switch to another window or buffer.
  local width = math.min(66, vim.o.columns - 2)
  local col = math.floor((vim.o.columns - width - 2) / 2)
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = col,
    width = width,
    height = 1,
    style = "minimal",
    border = "rounded",
    title = " File changed ",
    title_pos = "center",
    focusable = false,
    zindex = 150,
  })
  vim.wo[win].wrap = true
  local height = math.min(vim.api.nvim_win_text_height(win, {}).all, vim.o.lines - 3)
  vim.api.nvim_win_set_config(win, {
    relative = "editor",
    row = math.floor((vim.o.lines - height - 2) / 2),
    col = col,
    height = height,
  })
  vim.cmd.redraw()

  local input = require("util.input")
  local choice
  repeat
    local ok, key = pcall(vim.fn.getcharstr)
    if not ok then
      break
    end
    choice = choices[input.normalize_key(key):lower()]
  until choice ~= nil

  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_close(win, true)
  end
  return choice or ""
end

function M.on_file_changed(event)
  local reason = reasons[vim.v.fcs_reason]
  if reason and #vim.api.nvim_list_uis() > 0 then
    vim.v.fcs_choice = prompt(reason, event.file)
  else
    vim.v.fcs_choice = "ask"
  end
end

return M
