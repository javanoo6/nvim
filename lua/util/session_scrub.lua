local M = {}

local function is_managed_session(auto_session, path)
  if not auto_session or not path or path == "" or not path:match("%.vim$") then
    return false
  end

  local normalized = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
  local root = vim.fs.normalize(vim.fn.fnamemodify(auto_session.get_root_dir(), ":p"))
  return vim.fs.dirname(normalized) == root
end

-- Restore hook names are display labels, so inspect the exact SourcePre path
-- instead. Only files directly inside auto-session's configured root qualify.
function M.scrub(path)
  local auto_session = package.loaded["auto-session"]
  if not is_managed_session(auto_session, path) then
    return
  end

  path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
  if vim.fn.filereadable(path) == 0 then
    return
  end

  local lines = vim.fn.readfile(path)
  local has_saved_winminheight = false
  local has_saved_winminwidth = false
  for _, line in ipairs(lines) do
    if line:match("^let s:save_winminheight = ") then
      has_saved_winminheight = true
    elseif line:match("^let s:save_winminwidth = ") then
      has_saved_winminwidth = true
    end
  end

  local scrubbed = {}
  for _, line in ipairs(lines) do
    local orphaned_height = line:match("^let &winminheight = s:save_winminheight$") and not has_saved_winminheight
    local orphaned_width = line:match("^let &winminwidth = s:save_winminwidth$") and not has_saved_winminwidth
    if not (line:match("^setlocal includeformatexpr=") or orphaned_height or orphaned_width) then
      scrubbed[#scrubbed + 1] = line
    end
  end

  if #scrubbed ~= #lines then
    if vim.fn.writefile(scrubbed, path) ~= 0 then
      error("Failed to sanitize session: " .. path)
    end
  end
end

local function is_neotree_buffer(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false
  end

  local name = vim.api.nvim_buf_get_name(bufnr)
  if name ~= "" and vim.fn.filereadable(name) == 1 then
    return false
  end

  local ft = vim.bo[bufnr].filetype
  if (ft == "neo-tree" or ft == "neo-tree-popup") and vim.bo[bufnr].buftype == "nofile" then
    return true
  end

  local tail = vim.fn.fnamemodify(name, ":t")
  return tail:match("^neo%-tree .+ %[%d+%]$") ~= nil
end

function M.wipe_neotree_buffers()
  local command = package.loaded["neo-tree.command"]
  if command and type(command.execute) == "function" then
    pcall(command.execute, { action = "close" })
  end

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if is_neotree_buffer(bufnr) then
      pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
    end
  end
end

function M.wipe_orphaned_neotree_buffers(source)
  local source_pattern = type(source) == "string" and source ~= "" and ("^neo%-tree " .. vim.pesc(source) .. " %[%d+%]$") or nil
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if is_neotree_buffer(bufnr) and vim.fn.bufwinid(bufnr) == -1 then
      local tail = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")
      if not source_pattern or tail:match(source_pattern) or vim.b[bufnr].neo_tree_source == nil then
        pcall(vim.api.nvim_buf_delete, bufnr, { force = true })
      end
    end
  end
end

function M.before_save()
  M.wipe_neotree_buffers()
end

function M.after_restore()
  M.wipe_neotree_buffers()
end

function M.post_save()
  M.scrub(vim.v.this_session)
end

local function install_shada_guard()
  local auto_session = require("auto-session")
  if auto_session._custom_shada_guard_installed then
    return
  end
  auto_session._custom_shada_guard_installed = true

  -- Upstream runs `rshada!` unprotected inside restore_session_file, so a
  -- truncated `.vim.shada` aborts session restore and leaves restore_in_progress set.
  local restore_session_file = auto_session.restore_session_file
  auto_session.restore_session_file = function(session_path, opts)
    local ok, result = pcall(restore_session_file, session_path, opts)
    if ok then
      return result
    end

    local err = tostring(result)
    local config = require("auto-session.config")
    local shada_file = type(session_path) == "string" and (session_path .. ".shada") or nil
    if not (config.save_and_restore_shada and shada_file and err:match("Vim%(rshada%)")) then
      auto_session.restore_in_progress = false
      error(result, 0)
    end

    auto_session.restore_in_progress = false
    local removed = false
    if is_managed_session(auto_session, session_path) and vim.fn.filereadable(shada_file) == 1 then
      removed = vim.fn.delete(shada_file) == 0
    end
    vim.notify(
      ("Skipped corrupted session ShaDa (%s): %s"):format(removed and "removed" or "kept", vim.fn.fnamemodify(shada_file, ":t")),
      vim.log.levels.WARN
    )

    local prev_shada = config.save_and_restore_shada
    config.save_and_restore_shada = false
    local retry_ok, retry_result = pcall(restore_session_file, session_path, opts)
    config.save_and_restore_shada = prev_shada
    if not retry_ok then
      auto_session.restore_in_progress = false
      error(retry_result, 0)
    end
    return retry_result
  end
end

function M.setup()
  install_shada_guard()
  vim.api.nvim_create_autocmd("SourcePre", {
    group = vim.api.nvim_create_augroup("custom_session_scrub", { clear = true }),
    pattern = "*.vim",
    callback = function(event)
      M.scrub(event.file)
    end,
  })
end

return M
