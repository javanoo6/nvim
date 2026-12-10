local M = {}

function M.toggle()
  local terminal = require("snacks").terminal
  local current_tab = vim.api.nvim_get_current_tabpage()
  local hidden = false
  -- The terminal's lookup key includes cwd, which can change while its float is open.
  for _, instance in pairs(terminal.list()) do
    if instance:win_valid() and vim.api.nvim_win_get_tabpage(instance.win) == current_tab then
      instance:hide()
      hidden = true
    end
  end
  if not hidden then
    terminal.toggle()
  end
end

return M
