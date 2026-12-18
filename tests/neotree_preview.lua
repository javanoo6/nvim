-- Verify Neo-tree floating preview reads unloaded files directly from disk
-- without creating/loading real buffers or firing BufReadPost, skips
-- directories, and still shows unsaved edits for already-loaded buffers.
local repo = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local lazy_dir = vim.fn.stdpath("data") .. "/lazy/"
vim.opt.runtimepath:prepend(repo)
for _, name in ipairs({ "neo-tree.nvim", "nui.nvim", "plenary.nvim", "nvim-web-devicons" }) do
  vim.opt.runtimepath:append(lazy_dir .. name)
end

vim.o.columns = 160
vim.o.lines = 40

require("neo-tree").setup({})
require("neo-tree").ensure_config()
require("util.neotree_preview").setup()
local preview = require("neo-tree.sources.common.preview")

local fixture = vim.fn.tempname()
vim.fn.mkdir(fixture .. "/subdir", "p")
local unloaded_file = fixture .. "/Sample.java"
local loaded_file = fixture .. "/Loaded.java"
vim.fn.writefile({ "public class Sample {", "  int x = 1;", "}" }, unloaded_file)
vim.fn.writefile({ "public class Loaded {}" }, loaded_file)

local passed = 0
local function equal(actual, expected, label)
  assert(vim.deep_equal(actual, expected), label .. "\nactual: " .. vim.inspect(actual) .. "\nexpected: " .. vim.inspect(expected))
  passed = passed + 1
end

local function make_state(node)
  return {
    name = "filesystem",
    winid = vim.api.nvim_get_current_win(),
    current_position = "left",
    config = {
      use_float = true,
      use_image_nvim = false,
      use_snacks_image = false,
    },
    tree = {
      get_node = function()
        return node
      end,
    },
  }
end

local function find_preview_win()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local ok, val = pcall(vim.api.nvim_win_get_var, win, "neo_tree_preview")
    if ok and val == 1 then
      return win
    end
  end
  return nil
end

local function run()
  local buf_reads = 0
  local grp = vim.api.nvim_create_augroup("test_neotree_preview_reads", { clear = true })
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = grp,
    callback = function()
      buf_reads = buf_reads + 1
    end,
  })

  -- Unloaded file: preview renders lines without bufadd/bufload/BufReadPost.
  preview.show(make_state({
    type = "file",
    path = unloaded_file,
    get_id = function()
      return unloaded_file
    end,
  }))
  local pwin = find_preview_win()
  equal(pwin ~= nil, true, "Floating preview window created")
  local pbuf = vim.api.nvim_win_get_buf(pwin)
  equal(vim.api.nvim_buf_get_lines(pbuf, 0, -1, false), { "public class Sample {", "  int x = 1;", "}" }, "Unloaded file contents rendered")
  equal(vim.fn.bufnr(unloaded_file), -1, "Unloaded file was not added as a Neovim buffer")
  equal(buf_reads, 0, "Unloaded file preview did not fire BufReadPost")

  -- Directory: clears preview without adding a directory buffer.
  preview.show(make_state({
    type = "directory",
    path = fixture .. "/subdir",
    get_id = function()
      return fixture .. "/subdir"
    end,
  }))
  equal(vim.api.nvim_buf_get_lines(pbuf, 0, -1, false), { "" }, "Directory clears preview buffer")
  equal(vim.fn.bufnr(fixture .. "/subdir"), -1, "Directory was not added as a Neovim buffer")

  -- Already-loaded modified buffer: preview shows live unsaved edits.
  local lbuf = vim.fn.bufadd(loaded_file)
  vim.fn.bufload(lbuf)
  vim.api.nvim_buf_set_lines(lbuf, 0, -1, false, { "public class Loaded { /* unsaved */ }" })
  preview.show(make_state({
    type = "file",
    path = loaded_file,
    get_id = function()
      return loaded_file
    end,
  }))
  equal(vim.api.nvim_buf_get_lines(pbuf, 0, -1, false), { "public class Loaded { /* unsaved */ }" }, "Loaded buffer shows unsaved edits")

  preview.hide()
  vim.api.nvim_del_augroup_by_id(grp)
  vim.api.nvim_buf_delete(lbuf, { force = true })
end

local ok, err = xpcall(run, debug.traceback)
vim.fn.delete(fixture, "rf")
assert(ok, err)
print("Neo-tree preview: " .. passed .. " assertions passed")
