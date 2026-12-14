local M = {}

-- Upstream starts watching only after a restore and passes `towatch` straight
-- to `uv.new_fs_event():start()`, so resolve the real absolute HEAD path
-- through Git (handles nested directories and worktrees).
function M.setup()
  local git = require("auto-session.git")
  if M.installed then
    return
  end
  M.installed = true
  local start_watcher = git.start_watcher
  local stop_watcher = git.stop_watcher
  git.stop_watcher = function()
    local watcher = git.uv_git_watcher
    stop_watcher()
    if watcher and not watcher:is_closing() then
      watcher:close()
    end
  end
  git.start_watcher = function(cwd)
    local result = vim.system({ "git", "-C", cwd, "rev-parse", "--path-format=absolute", "--git-path", "HEAD" }, { text = true }):wait()
    -- Upstream stops handles without closing them, including when rearming.
    M.stop()
    if result.code == 0 then
      local head_path = vim.trim(result.stdout or "")
      if head_path ~= "" then
        start_watcher(cwd, vim.fs.normalize(head_path))
      end
    end
  end
  vim.api.nvim_create_autocmd("DirChanged", {
    group = vim.api.nvim_create_augroup("custom_session_branch", { clear = true }),
    pattern = "global",
    callback = function()
      if not require("auto-session").restore_in_progress then
        M.start()
      end
    end,
  })
end

function M.stop()
  require("auto-session.git").stop_watcher()
end

function M.start()
  local config = require("auto-session.config")
  if config.enabled and config.git_use_branch_name and config.git_auto_restore_on_branch_change then
    require("auto-session.git").start_watcher(vim.fn.getcwd(-1, -1))
  else
    M.stop()
  end
end

-- Restoring a session while a floating window (e.g. snacks.terminal or LazyGit)
-- is focused makes the session's `:only` / `:edit` open files inside that float.
function M.before_restore()
  pcall(vim.cmd, "stopinsert")

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].filetype == "lazygit" then
      require("util.lazygit_open").close_lazygit()
      break
    end
  end

  local snacks = package.loaded["snacks"]
  if snacks and snacks.terminal and type(snacks.terminal.list) == "function" then
    for _, instance in pairs(snacks.terminal.list()) do
      if instance:win_valid() then
        local cfg = vim.api.nvim_win_get_config(instance.win)
        if cfg.relative ~= "" then
          pcall(function()
            instance:hide()
          end)
        end
      end
    end
  end

  local current = vim.api.nvim_get_current_win()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) then
      local cfg = vim.api.nvim_win_get_config(win)
      if cfg.relative ~= "" and (cfg.focusable ~= false or win == current) then
        pcall(vim.api.nvim_win_close, win, true)
      end
    end
  end
end

return M
