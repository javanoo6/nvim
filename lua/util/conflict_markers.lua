local M = {}

local function git_root()
  local root = require("util").get_root()
  local output = vim.fn.systemlist({ "git", "-C", root, "rev-parse", "--show-toplevel" })
  if vim.v.shell_error ~= 0 or not output[1] or output[1] == "" then
    return nil
  end
  return output[1]
end

local function tracked_files(root)
  -- vim.fn.system replaces NUL bytes with SOH, losing ls-files -z boundaries.
  local result = vim.system({ "git", "-C", root, "ls-files", "-z" }):wait()
  if result.code ~= 0 then
    return nil
  end
  return vim.split(result.stdout, "\0", { plain = true, trimempty = true })
end

local function is_markdown(path)
  return path:match("%.md$") or path:match("%.markdown$")
end

local function marker_size(line, char)
  local marker, rest = line:match("^(" .. char .. "+)(.*)$")
  if marker and (rest == "" or (char ~= "=" and rest:match("^%s"))) then
    return #marker
  end
end

local function find_blocks(lines, skip_fences)
  local blocks = {}
  local block, fence
  for index, line in ipairs(lines) do
    local indent, marker, rest
    if skip_fences then
      indent, marker, rest = line:match("^( *)([`~]+)(.*)$")
    end
    if indent and #indent <= 3 and #marker >= 3 and marker == marker:sub(1, 1):rep(#marker) then
      if not fence then
        fence = marker
      elseif marker:sub(1, #fence) == fence and rest:match("^%s*$") then
        fence = nil
      end
    elseif not fence then
      local size = marker_size(line, "<")
      if size and size >= 7 then
        block = { start = index, size = size }
      elseif block then
        if not block.base and not block.separator and marker_size(line, "|") == block.size then
          block.base = index
        elseif not block.separator and marker_size(line, "=") == block.size then
          block.separator = index
        elseif marker_size(line, ">") == block.size then
          if block.separator then
            block.finish = index
            blocks[#blocks + 1] = block
          end
          block = nil
        end
      end
    end
  end
  return blocks
end

local function marker_items_for_file(root, file)
  local path = root .. "/" .. file
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return {}
  end

  local items = {}
  for _, block in ipairs(find_blocks(lines, is_markdown(file))) do
    local markers = { block.start }
    if block.base then
      markers[#markers + 1] = block.base
    end
    vim.list_extend(markers, { block.separator, block.finish })
    for _, index in ipairs(markers) do
      table.insert(items, {
        filename = path,
        lnum = index,
        col = 1,
        text = lines[index],
      })
    end
  end

  return items
end

local function conflict_blocks()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  return lines, find_blocks(lines, false)
end

local function block_at_cursor(blocks)
  local cursor = vim.api.nvim_win_get_cursor(0)[1]

  for _, block in ipairs(blocks) do
    if cursor >= block.start and cursor <= block.finish then
      return block
    end
  end

  for _, block in ipairs(blocks) do
    if block.start > cursor then
      return block
    end
  end

  return blocks[1]
end

local function slice(lines, first, last)
  if not first or not last or first > last then
    return {}
  end

  local result = {}
  for index = first, last do
    table.insert(result, lines[index])
  end
  return result
end

local function replacement_lines(lines, block, side)
  local ours_end = (block.base or block.separator) - 1
  local ours = slice(lines, block.start + 1, ours_end)
  local theirs = slice(lines, block.separator + 1, block.finish - 1)

  if side == "ours" then
    return ours
  elseif side == "theirs" then
    return theirs
  elseif side == "both" then
    return vim.list_extend(ours, theirs)
  elseif side == "none" then
    return {}
  end

  error("Unknown conflict side: " .. tostring(side))
end

function M.choose(side)
  local lines, blocks = conflict_blocks()
  local block = block_at_cursor(blocks)

  if not block then
    vim.notify("No conflict marker block found", vim.log.levels.WARN)
    return
  end

  vim.api.nvim_buf_set_lines(0, block.start - 1, block.finish, false, replacement_lines(lines, block, side))
end

function M.next()
  local _, blocks = conflict_blocks()
  if vim.tbl_isempty(blocks) then
    vim.notify("No conflict marker block found", vim.log.levels.WARN)
    return
  end

  local cursor = vim.api.nvim_win_get_cursor(0)[1]
  for _, block in ipairs(blocks) do
    if block.start > cursor then
      vim.api.nvim_win_set_cursor(0, { block.start, 0 })
      return
    end
  end

  vim.api.nvim_win_set_cursor(0, { blocks[1].start, 0 })
end

function M.prev()
  local _, blocks = conflict_blocks()
  if vim.tbl_isempty(blocks) then
    vim.notify("No conflict marker block found", vim.log.levels.WARN)
    return
  end

  local cursor = vim.api.nvim_win_get_cursor(0)[1]
  for index = #blocks, 1, -1 do
    if blocks[index].start < cursor then
      vim.api.nvim_win_set_cursor(0, { blocks[index].start, 0 })
      return
    end
  end

  vim.api.nvim_win_set_cursor(0, { blocks[#blocks].start, 0 })
end

function M.open_merge()
  if vim.t.conflict_marker_merge then
    return
  end
  local lines, blocks = conflict_blocks()
  if #blocks == 0 then
    vim.notify("No conflict marker block found", vim.log.levels.WARN)
    return
  end
  local source = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local function side_buffer(side)
    local content = vim.deepcopy(lines)
    for index = #blocks, 1, -1 do
      local block = blocks[index]
      for _ = block.start, block.finish do
        table.remove(content, block.start)
      end
      local replacement = replacement_lines(lines, block, side)
      for offset = #replacement, 1, -1 do
        table.insert(content, block.start, replacement[offset])
      end
    end
    local buffer = vim.api.nvim_create_buf(false, true)
    vim.bo[buffer].bufhidden = "wipe"
    vim.bo[buffer].filetype = vim.bo[source].filetype
    vim.api.nvim_buf_set_lines(buffer, 0, -1, false, content)
    vim.bo[buffer].modifiable = false
    return buffer
  end
  local ours, theirs = side_buffer("ours"), side_buffer("theirs")
  vim.cmd.tabnew()
  vim.t.conflict_marker_merge = true
  vim.api.nvim_win_set_buf(0, source)
  local result_win = vim.api.nvim_get_current_win()
  vim.cmd("leftabove split")
  vim.api.nvim_win_set_buf(0, ours)
  vim.wo.winbar = " Ours (from markers)"
  vim.cmd.diffthis()
  vim.cmd("rightbelow vsplit")
  vim.api.nvim_win_set_buf(0, theirs)
  vim.wo.winbar = " Theirs (from markers)"
  vim.cmd.diffthis()
  vim.api.nvim_set_current_win(result_win)
  vim.wo.winbar = " Merge result — <leader>Co/Ct/Cb/C0 choose; <leader>Gq close"
  vim.cmd.diffthis()
  vim.api.nvim_win_set_cursor(0, cursor)
end

function M.close_merge()
  if vim.t.conflict_marker_merge then
    -- The source remains visible in the original tab, including unsaved edits.
    vim.cmd.tabclose()
  else
    vim.cmd.DiffviewClose()
  end
end

function M.find(opts)
  opts = opts or {}

  local root = git_root()
  if not root then
    vim.notify("Not inside a Git repository", vim.log.levels.WARN)
    return
  end

  local files = tracked_files(root)
  if not files then
    vim.notify("Could not list tracked files", vim.log.levels.ERROR)
    return
  end

  local items = {}
  for _, file in ipairs(files) do
    for _, item in ipairs(marker_items_for_file(root, file)) do
      table.insert(items, item)
    end
  end

  if vim.tbl_isempty(items) then
    vim.notify("No committed conflict markers found")
    return
  end

  vim.fn.setqflist({}, "r", {
    title = "Committed conflict markers",
    items = items,
  })
  vim.cmd.copen()

  if not opts.list_only then
    pcall(vim.cmd.cfirst)
    M.open_merge()
  end

  vim.notify(("Found %d conflict marker lines"):format(#items))
end

function M.setup()
  vim.api.nvim_create_user_command("GitConflictMerge", M.open_merge, {
    desc = "Open ours/theirs/result panes from current buffer conflict markers",
  })
  vim.api.nvim_create_user_command("GitConflictMarkers", function(command)
    M.find({ list_only = command.bang })
  end, {
    bang = true,
    desc = "Find committed Git conflict markers in tracked files",
  })
end

return M
