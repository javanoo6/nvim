-- ./lua/config/lazy.lua

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local function git(args)
    local output = vim.fn.system(vim.list_extend({ "git" }, args))
    assert(vim.v.shell_error == 0, output)
  end

  local temp
  local ok, output = pcall(function()
    local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"
    local pin
    if vim.uv.fs_stat(lockfile) then
      local lock = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))
      pin = lock["lazy.nvim"] and lock["lazy.nvim"].commit
      assert(not pin or (type(pin) == "string" and #pin == 40 and pin:match("^%x+$")), "Invalid lazy.nvim revision in " .. lockfile)
    end

    vim.fn.mkdir(vim.fs.dirname(lazypath), "p")
    local mkdir_err
    temp, mkdir_err = vim.uv.fs_mkdtemp(lazypath .. ".bootstrap.XXXXXX")
    assert(temp, mkdir_err)
    local staged = temp .. "/lazy.nvim"
    git({ "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", staged })
    if pin then
      git({ "-C", staged, "checkout", "--detach", pin })
    end
    local renamed, rename_error = vim.uv.fs_rename(staged, lazypath)
    assert(renamed or vim.uv.fs_stat(lazypath .. "/lua/lazy/init.lua"), rename_error)
  end)
  if temp then
    vim.fn.delete(temp, "rf")
  end
  if not ok then
    error(
      "Failed to install lazy.nvim at "
        .. lazypath
        .. ":\n"
        .. tostring(output)
        .. "\nCheck Git, network access, and destination permissions, then restart Neovim.",
      0
    )
  end
end
vim.opt.rtp:prepend(lazypath)

-- Create LazyFile event before loading plugins
local Event = require("lazy.core.handler.event")

Event.mappings.LazyFile = { id = "LazyFile", event = { "BufReadPost", "BufNewFile", "BufWritePre" } }
Event.mappings["User LazyFile"] = Event.mappings.LazyFile

require("lazy").setup({
  spec = {
    { import = "plugins" },
  },
  defaults = {
    lazy = false,
    version = false,
  },
  install = { colorscheme = { "tokyonight" } },
  checker = { enabled = false },
  rocks = { enabled = false },
  performance = {
    rtp = {
      disabled_plugins = {
        "2html_plugin",
        "gzip",
        "netrwPlugin",
        "rplugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
