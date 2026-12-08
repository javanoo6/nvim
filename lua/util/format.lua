local M = {}

M.standalone_filetypes = {
  html = true,
  java = true,
  json = true,
  jsonc = true,
  json5 = true,
  markdown = true,
  python = true,
  sh = true,
  toml = true,
  xhtml = true,
  xml = true,
  xslt = true,
  yaml = true,
  ["yaml.helm-values"] = true,
  zsh = true,
}

function M.options(bufnr, opts)
  bufnr = bufnr == 0 and vim.api.nvim_get_current_buf() or bufnr
  local ft = vim.bo[bufnr].filetype
  local default_timeout = 10000
  if M.standalone_filetypes[ft] then
    local ok, formatter = pcall(require, "intellij-formatter")
    if ok then
      local ready, err = formatter.available()
      local settings = formatter.options()
      local can_auto_install = settings.auto_install and not settings.jar and vim.fn.executable(settings.java) == 1
      if not ready and not can_auto_install then
        return nil, err
      end
      default_timeout = formatter.timeout()
    elseif vim.fn.executable("java") ~= 1 then
      return nil, "Standalone IntelliJ formatter requires java on PATH"
    else
      default_timeout = 30000
    end
  end
  opts = vim.tbl_extend("force", { bufnr = bufnr, timeout_ms = default_timeout, lsp_format = "fallback" }, opts or {})
  if M.standalone_filetypes[ft] or ft == "c" or ft == "cpp" then
    opts.lsp_format = "never"
  end
  return opts
end

function M.format(bufnr, opts, callback)
  local prepared, err = M.options(bufnr, opts)
  if not prepared then
    if callback then
      callback(err)
    else
      vim.notify(err, vim.log.levels.WARN, { title = "Formatting" })
    end
    return false
  end
  return vim.api.nvim_buf_call(prepared.bufnr, function()
    return require("conform").format(prepared, callback)
  end)
end

return M
