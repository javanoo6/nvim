local M = {}
local after_exit_by_job = {}

function M.on_next_exit(job_id, callback)
  if type(job_id) ~= "number" or type(callback) ~= "function" then
    return function() end
  end
  after_exit_by_job[job_id] = callback
  return function()
    if after_exit_by_job[job_id] == callback then
      after_exit_by_job[job_id] = nil
    end
  end
end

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
    local after_exit = after_exit_by_job[job]
    after_exit_by_job[job] = nil
    local directory
    if vim.fn.filereadable(handoff) == 1 then
      directory = vim.uv.fs_realpath(table.concat(vim.fn.readfile(handoff, "b"), "\n"))
      vim.fn.delete(handoff)
    end
    if on_exit then
      on_exit(job, code, event)
    end
    if
      code == 0
      and directory
      and directory ~= root
      and vim.fn.isdirectory(directory) == 1
      and vim.api.nvim_get_current_tabpage() == tab
    then
      local name = vim.api.nvim_buf_get_name(0)
      vim.cmd.tcd(vim.fn.fnameescape(directory))
      if name ~= "" and vim.bo.buftype == "" and not vim.fs.relpath(directory, name) then
        local relative = root and vim.fs.relpath(root, name)
        local target = relative and vim.fs.joinpath(directory, relative)
        if target and vim.fn.filereadable(target) == 1 then
          vim.cmd("hide edit " .. vim.fn.fnameescape(target))
        else
          vim.cmd("hide enew")
        end
      end
    end
    if after_exit then
      vim.schedule(after_exit)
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
