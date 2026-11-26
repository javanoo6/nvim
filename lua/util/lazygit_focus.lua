local M = {}
local active_selection

local function git(dir, ...)
  local result = vim.system({ "git", "--no-optional-locks", "-C", dir, ... }):wait(500)
  return result.code == 0 and result.stdout or nil
end

local function changed_path()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" or vim.bo.buftype ~= "" or name:find("%c") or vim.fn.executable("git") == 0 then
    return
  end

  local dir = vim.uv.fs_realpath(vim.fs.dirname(name))
  if not dir then
    return
  end
  local root = git(dir, "rev-parse", "--show-toplevel")
  if not root then
    return
  end
  root = root:gsub("\n$", "")
  local path = vim.fs.relpath(root, vim.fs.joinpath(dir, vim.fs.basename(name)))
  if not path then
    return
  end

  local status = git(root, "status", "--porcelain=v1", "-z", "--untracked-files=all")
  if not status then
    return
  end

  -- LazyGit's search is a substring match and ignores case for lowercase queries.
  -- Require a unique match before moving the selection, including rename sources.
  local query = " " .. path
  local fold_case = path == vim.fn.tolower(path)
  local needle = fold_case and vim.fn.tolower(query) or query
  local found, rename_source = false, false
  for entry in status:gmatch("[^%z]+") do
    local candidate = rename_source and entry or entry:sub(4)
    if not rename_source and candidate == path then
      found = true
    else
      local row = " " .. candidate
      if (fold_case and vim.fn.tolower(row) or row):find(needle, 1, true) then
        return
      end
    end
    rename_source = not rename_source and entry:sub(1, 2):find("[RC]") ~= nil
  end
  if found then
    return root, query
  end
end

function M.open()
  local source = vim.api.nvim_get_current_buf()
  local root, query
  if vim.fn.executable("lazygit") == 1 then
    root, query = changed_path()
  end
  require("lazygit").lazygit(root)
  local buf = vim.api.nvim_get_current_buf()
  -- lazygit.nvim creates the float synchronously and schedules the terminal job.
  if query and buf ~= source and vim.bo[buf].filetype == "lazygit" and vim.bo[buf].buftype ~= "terminal" then
    vim.b[buf].lazygit_focus_query = query
  end
end

local function tree_visible(lines)
  for _, line in ipairs(lines) do
    if line:find("^│%s*▼ ") or line:find("^│%s*▶ ") then
      return true
    end
  end
  return false
end

local function files_position(lines)
  local top
  for row, line in ipairs(lines) do
    if line:find("^╭─%[2%]─Files") then
      top = row
    elseif top and line:find("^╰") then
      local frame = line:match("^╰.-╯")
      local selected, total
      if frame then
        selected, total = frame:match("(%d+) of (%d+)")
      end
      return tonumber(selected), tonumber(total), row - top - 1
    end
  end
end

function M.select(buf)
  local query = vim.b[buf].lazygit_focus_query
  if not query then
    return
  end
  vim.b[buf].lazygit_focus_query = nil
  local job = vim.b[buf].terminal_job_id
  if not job then
    return
  end

  local phase, restore_tree = "open", false
  local deadline = vim.uv.now() + 1500
  local namespace = vim.api.nvim_create_namespace("lazygit_focus")
  local cancelled = false
  local function on_key(_, typed)
    cancelled = cancelled or (typed ~= "" and vim.api.nvim_get_current_buf() == buf)
  end
  active_selection = on_key
  vim.on_key(on_key, namespace)

  local function stop()
    active_selection = nil
    vim.on_key(nil, namespace)
  end

  local function poll()
    if active_selection ~= on_key then
      return
    end
    if cancelled or vim.api.nvim_get_current_buf() ~= buf then
      return stop()
    end
    if vim.uv.now() >= deadline then
      if phase == "prompt" or phase == "matches" then
        vim.api.nvim_chan_send(job, "\27")
      end
      return stop()
    end

    -- Wait for each redraw and paste filenames only into the search prompt.
    local lines = vim.api.nvim_buf_get_lines(buf, -vim.api.nvim_win_get_height(0) - 1, -1, false)
    local footer = lines[#lines] or ""
    local files_ready = footer:find("^Stage: ") and footer:find(" | Stash: ", 1, true)
    if phase == "open" and files_ready then
      restore_tree = tree_visible(lines)
      vim.api.nvim_chan_send(job, restore_tree and "`" or "/")
      phase = restore_tree and "flat" or "prompt"
    elseif phase == "flat" and files_ready and not tree_visible(lines) then
      vim.api.nvim_chan_send(job, "/")
      phase = "prompt"
    elseif phase == "prompt" and (footer:find("^Search:%s*$") or footer:find("^Filter:%s*$")) then
      vim.api.nvim_chan_send(job, "\27[200~" .. query .. "\27[201~\r")
      phase = "matches"
    elseif
      phase == "matches"
      and (
        footer:find("^Search: matches for '")
        or footer:find("^Search: No matches for '")
        or footer:find("^Filter: matches for '")
        or footer:find("^Filter: No matches for '")
      )
    then
      vim.api.nvim_chan_send(job, "\27")
      if not restore_tree then
        return stop()
      end
      phase = "restore"
    elseif phase == "restore" and files_ready then
      vim.api.nvim_chan_send(job, "`")
      phase = "reveal"
    elseif phase == "reveal" and files_ready and tree_visible(lines) then
      local selected, total, height = files_position(lines)
      if selected and total > height then
        -- Restoring the tree preserves the selection but can reset the scroll
        -- position. Navigation brings the row into view even at a list boundary.
        local keys = selected == total and "j" or selected == 1 and "k" or "kj"
        vim.api.nvim_chan_send(job, keys)
      end
      return stop()
    end

    vim.defer_fn(poll, 20)
  end
  vim.defer_fn(poll, 20)
end

return M
