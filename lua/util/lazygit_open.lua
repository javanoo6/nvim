local M = {}

function M.track_directory(command, opts)
  local start = opts.cwd or vim.uv.cwd()
  for index, arg in ipairs(command) do
    if arg == "-p" or arg == "-w" then
      start = command[index + 1]
      break
    end
  end
  local root = start and vim.fs.root(vim.uv.fs_realpath(start) or start, ".git")
  local tab = vim.api.nvim_get_current_tabpage()
  local handoff = vim.fn.tempname()
  opts.env = vim.tbl_extend("force", opts.env or {}, { LAZYGIT_NEW_DIR_FILE = handoff })

  local on_exit = opts.on_exit
  opts.on_exit = function(job, code, event)
    local directory
    if vim.fn.filereadable(handoff) == 1 then
      directory = vim.uv.fs_realpath(table.concat(vim.fn.readfile(handoff, "b"), "\n"))
      vim.fn.delete(handoff)
    end
    if on_exit then
      on_exit(job, code, event)
    end
    if code ~= 0 or not directory or directory == root or vim.fn.isdirectory(directory) ~= 1 then
      return
    end
    if vim.api.nvim_get_current_tabpage() ~= tab then
      return
    end

    local name = vim.api.nvim_buf_get_name(0)
    vim.cmd.tcd(vim.fn.fnameescape(directory))
    if name == "" or vim.bo.buftype ~= "" or vim.fs.relpath(directory, name) then
      return
    end
    local relative = root and vim.fs.relpath(root, name)
    local target = relative and vim.fs.joinpath(directory, relative)
    if target and vim.fn.filereadable(target) == 1 then
      vim.cmd("hide edit " .. vim.fn.fnameescape(target))
    else
      vim.cmd("hide enew")
    end
  end
end

function M.close_lazygit()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local bufnr = vim.api.nvim_win_get_buf(win)
    if vim.bo[bufnr].filetype == "lazygit" then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].filetype == "lazygit" then
      pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
    end
  end

  LAZYGIT_BUFFER = nil
  LAZYGIT_LOADED = false
  vim.g.lazygit_opened = 0
end

function M.open_file(path)
  M.close_lazygit()
  vim.cmd.edit(vim.fn.fnameescape(path))
end

function M.open_diffview()
  local cwd = vim.fn.getcwd()
  vim.cmd.stopinsert()
  M.close_lazygit()
  vim.cmd.DiffviewOpen({ args = { "-C=" .. cwd } })
end

return M
