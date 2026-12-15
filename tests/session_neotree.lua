-- Verify auto-session save/restore and Neo-tree open guards prevent E95 buffer name collisions.
local repo = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(repo)
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/lazy/auto-session")
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/lazy/bufferline.nvim")

local root = vim.fn.tempname()
local sessions = root .. "/sessions"
vim.fn.mkdir(sessions, "p")

local scrub = require("util.session_scrub")
local auto = require("auto-session")
local spec = require("plugins.sessions")
local opts = vim.deepcopy(spec.opts)
opts.root_dir = sessions
opts.auto_save, opts.auto_restore = false, false
opts.git_use_branch_name, opts.git_auto_restore_on_branch_change = false, false
opts.session_lens = { load_on_setup = false }
spec.config(nil, opts)

local passed = 0
local function equal(actual, expected, label)
  assert(vim.deep_equal(actual, expected), label .. "\nactual: " .. vim.inspect(actual) .. "\nexpected: " .. vim.inspect(expected))
  passed = passed + 1
end

local function run()
  local source = root .. "/Example.lua"
  vim.fn.writefile({ "return 1" }, source)

  -- Saving a session while a Neo-tree buffer is the only window strips it cleanly.
  local nt_buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(nt_buf, "neo-tree filesystem [1]")
  vim.bo[nt_buf].buftype = "nofile"
  vim.bo[nt_buf].filetype = "neo-tree"
  vim.bo[nt_buf].bufhidden = "hide"
  vim.cmd("silent only")
  vim.api.nvim_set_current_buf(nt_buf)
  equal(auto.save_session("neotree-save", { show_message = false }), true, "Session save succeeds when Neo-tree is the only window")
  local nt_saved = vim.v.this_session
  equal(table.concat(vim.fn.readfile(nt_saved), "\n"):find("neo-tree", 1, true), nil, "Saved session omits Neo-tree buffers")
  equal(vim.api.nvim_buf_is_valid(nt_buf), false, "Pre-save hook wiped Neo-tree buffer")

  -- Restoring a legacy session with a saved Neo-tree buffer wipes the ghost buffer.
  local legacy_nt = sessions .. "/legacy_neotree.vim"
  vim.fn.writefile({
    "let SessionLoad = 1",
    "silent only",
    "silent tabonly",
    "enew",
    "file neo-tree\\ filesystem\\ [1]",
    "setlocal bufhidden=hide nobuflisted buftype=nofile filetype=neo-tree",
    "let v:this_session = expand('<sfile>:p')",
    "unlet SessionLoad",
  }, legacy_nt)
  equal(auto.restore_session_file(legacy_nt, { show_message = false }), true, "Legacy session with Neo-tree buffer restores")
  local remaining_nt = {}
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_get_name(b):match("neo%-tree ") or vim.bo[b].filetype == "neo-tree" then
      remaining_nt[#remaining_nt + 1] = b
    end
  end
  equal(remaining_nt, {}, "Post-restore hook wipes legacy Neo-tree buffers")

  -- wipe_orphaned_neotree_buffers removes hidden Neo-tree buffers without touching visible ones or real files.
  local hidden_nt = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(hidden_nt, "neo-tree filesystem [1]")
  vim.bo[hidden_nt].buftype = "nofile"
  vim.bo[hidden_nt].filetype = "neo-tree"

  local visible_nt = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(visible_nt, "neo-tree filesystem [2]")
  vim.bo[visible_nt].buftype = "nofile"
  vim.bo[visible_nt].filetype = "neo-tree"
  vim.b[visible_nt].neo_tree_source = "filesystem"
  vim.api.nvim_set_current_buf(visible_nt)

  local real_buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_name(real_buf, source)

  scrub.wipe_orphaned_neotree_buffers("filesystem")
  equal(vim.api.nvim_buf_is_valid(hidden_nt), false, "Hidden Neo-tree buffer wiped before open")
  equal(vim.api.nvim_buf_is_valid(visible_nt), true, "Visible Neo-tree buffer preserved")
  equal(vim.api.nvim_buf_is_valid(real_buf), true, "Real file buffer preserved")
  vim.api.nvim_buf_delete(visible_nt, { force = true })
end

local ok, err = xpcall(run, debug.traceback)
vim.api.nvim_clear_autocmds({ group = "custom_session_scrub" })
require("auto-session.config").auto_save = false
vim.cmd.cd(vim.fn.fnameescape(repo))
vim.fn.delete(root, "rf")
assert(ok, err)
print("Session Neo-tree: " .. passed .. " assertions passed")
