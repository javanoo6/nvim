local M = {}
local tool = "conda:clang-tools@23.1.6"
local installing = false

function M.supported()
  local host = vim.uv.os_uname()
  return host.sysname == "Linux" and (host.machine == "aarch64" or host.machine == "arm64")
end

local function add_installed()
  local result = vim.system({ "mise", "where", tool }, { text = true }):wait(3000)
  if result.code ~= 0 then
    return false
  end
  local bin = vim.trim(result.stdout or "") .. "/bin"
  if vim.fn.executable(bin .. "/clangd") ~= 1 then
    return false
  end
  if not vim.tbl_contains(vim.split(vim.env.PATH or "", ":", { plain = true }), bin) then
    vim.env.PATH = bin .. ":" .. (vim.env.PATH or "")
  end
  return true
end

function M.install()
  if installing then
    return
  end
  local current = vim.fn.exepath("clangd")
  if current ~= "" and not current:find("/mise/shims/", 1, true) then
    return
  end
  if vim.fn.executable("mise") ~= 1 then
    vim.notify("clangd on Linux ARM64 needs mise or a system clangd. Install one, then run :ClangdInstall", vim.log.levels.ERROR)
    return
  end
  if add_installed() then
    return
  end
  installing = true
  vim.notify("Installing clangd for Linux ARM64 with mise")
  local ok, err = pcall(vim.system, { "mise", "install", tool }, { text = true }, function(result)
    vim.schedule(function()
      installing = false
      if result.code == 0 and add_installed() then
        vim.notify("clangd installed. Reopen C/C++ files to start the language server.")
      else
        vim.notify("clangd install failed; retry with :ClangdInstall\n" .. (result.stderr or ""), vim.log.levels.ERROR)
      end
    end)
  end)
  if not ok then
    installing = false
    vim.notify("clangd install failed; retry with :ClangdInstall\n" .. tostring(err), vim.log.levels.ERROR)
  end
end

function M.setup()
  if not M.supported() then
    return
  end
  vim.api.nvim_create_user_command("ClangdInstall", M.install, { desc = "Install clangd on Linux ARM64", force = true })
  M.install()
end

return M
