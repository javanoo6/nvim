local M = {}

local group = vim.api.nvim_create_augroup("custom_intellij_git_diff", { clear = true })

local function is_revision_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "nofile" then
    return false
  end
  return vim.startswith(vim.api.nvim_buf_get_name(bufnr), "intellij-git://")
end

function M.close()
  local closed = false
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_revision_buf(vim.api.nvim_win_get_buf(win)) then
      pcall(vim.api.nvim_win_close, win, true)
      closed = true
    end
  end
  return closed
end

local function restore_keymap(bufnr, prev)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  pcall(vim.keymap.del, "n", "q", { buffer = bufnr })
  if prev and prev.buffer == 1 and (prev.rhs or prev.callback) then
    vim.keymap.set("n", "q", prev.callback or prev.rhs, {
      buffer = bufnr,
      silent = prev.silent == 1,
      noremap = prev.noremap == 1,
      expr = prev.expr == 1,
      nowait = prev.nowait == 1,
      desc = prev.desc,
    })
  end
end

local function attach_close_key(scratch_buf)
  if not is_revision_buf(scratch_buf) then
    return
  end

  vim.keymap.set("n", "q", M.close, {
    buffer = scratch_buf,
    nowait = true,
    silent = true,
    desc = "Close IntelliJ Git diff",
  })

  local bound = {}
  local seen = { [scratch_buf] = true }
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local bufnr = vim.api.nvim_win_get_buf(win)
    if not seen[bufnr] and vim.wo[win].diff then
      seen[bufnr] = true
      local prev = vim.api.nvim_buf_call(bufnr, function()
        return vim.fn.maparg("q", "n", false, true)
      end)
      vim.keymap.set("n", "q", M.close, {
        buffer = bufnr,
        nowait = true,
        silent = true,
        desc = "Close IntelliJ Git diff",
      })
      bound[#bound + 1] = { bufnr = bufnr, prev = prev }
    end
  end

  if #bound > 0 then
    vim.api.nvim_create_autocmd({ "BufWipeout", "BufUnload" }, {
      group = group,
      buffer = scratch_buf,
      once = true,
      desc = "Restore q mapping when IntelliJ Git diff closes",
      callback = function()
        for _, entry in ipairs(bound) do
          restore_keymap(entry.bufnr, entry.prev)
        end
      end,
    })
  end
end

function M.open(rev)
  require("intellij-lsp.git.diff").open(rev or "")
end

function M.toggle()
  if M.close() then
    return
  end
  require("lazy").load({ plugins = { "intellij-lsp.nvim" } })
  M.open("")
end

function M.setup()
  require("intellij-lsp.git.highlights").setup()
  vim.api.nvim_clear_autocmds({ group = group })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    pattern = "intellij-git://*",
    desc = "Map q to close IntelliJ Git diff",
    callback = function(args)
      attach_close_key(args.buf)
    end,
  })
  vim.api.nvim_create_user_command("IntellijGitDiff", function(args)
    M.open(args.args)
  end, {
    nargs = "?",
    desc = "Diff the current file against the index, or against a given revision",
  })
end

return M
