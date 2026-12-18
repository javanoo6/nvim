local M = {}
local original_config
local original_find_root
local original_status_reset
local rocksdb_recovered = {}

function M.is_rocksdb_wal_error(err)
  local msg = type(err) == "table" and (err.message or tostring(err)) or tostring(err or "")
  return msg:find("While creating a new Db, wal_dir contains existing log file", 1, true) ~= nil
end

function M.index_dir_from_log(system_path)
  if type(system_path) ~= "string" or system_path == "" then
    return nil
  end
  local log = require("intellij-lsp.client").server_log_path(system_path)
  if vim.fn.filereadable(log) ~= 1 then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, log)
  if not ok or type(lines) ~= "table" then
    return nil
  end
  for i = #lines, math.max(1, #lines - 400), -1 do
    local dir = lines[i]:match("Index directory:%s*(.+)$")
    if dir and dir ~= "" then
      return vim.fs.normalize(vim.trim(dir))
    end
  end
  return nil
end

function M.is_safe_index_dir(index_dir, system_path)
  if type(index_dir) ~= "string" or index_dir == "" then
    return false
  end
  local norm = vim.fs.normalize(index_dir)
  if norm:match("/JetBrains/IntelliJServer/workspaces/[^/]+/index") then
    return true
  end
  if type(system_path) == "string" and system_path ~= "" then
    local base = vim.fs.normalize(system_path):gsub("/+$", "")
    if vim.startswith(norm, base .. "/") then
      return true
    end
  end
  return false
end

function M.recover_corrupt_rocksdb(root, config)
  if type(root) ~= "string" or root == "" or type(config) ~= "table" then
    return false
  end
  local root_key = vim.fs.normalize(root)
  if rocksdb_recovered[root_key] then
    return false
  end
  local index_dir = M.index_dir_from_log(config.system_path)
  if not M.is_safe_index_dir(index_dir, config.system_path) or not vim.uv.fs_stat(index_dir) then
    return false
  end
  rocksdb_recovered[root_key] = true
  vim.notify("IntelliJ LSP: corrupt RocksDB WAL detected; clearing index cache and restarting...", vim.log.levels.WARN, { title = "Java" })

  vim.schedule(function()
    local factory = require("intellij-lsp.client")
    local launch = require("intellij-lsp.launch")
    local clients = {}
    local seen_buf = {}
    local buffers = {}
    for _, c in ipairs(vim.lsp.get_clients({ name = factory.NAME, _uninitialized = true })) do
      local c_root = c.config.root_dir and vim.fs.normalize(c.config.root_dir)
      if c_root == root_key then
        clients[#clients + 1] = c
        for bufnr in pairs(c.attached_buffers) do
          if not seen_buf[bufnr] then
            seen_buf[bufnr] = true
            buffers[#buffers + 1] = bufnr
          end
        end
        c:stop(true)
      end
    end

    local started = vim.uv.hrtime()
    local shared_pid
    local function resume()
      for _, c in ipairs(clients) do
        if vim.lsp.get_client_by_id(c.id) then
          if vim.uv.hrtime() - started > 10000000000 then
            vim.notify("IntelliJ LSP: server did not stop; corrupt index not deleted", vim.log.levels.ERROR, { title = "Java" })
            return
          end
          vim.defer_fn(resume, 100)
          return
        end
      end

      if config.shared_root then
        if not shared_pid then
          shared_pid = launch.shared_server_pid(config.shared_root)
          if shared_pid then
            vim.uv.kill(shared_pid, "sigterm")
          end
        end
        if shared_pid and vim.uv.kill(shared_pid, 0) == 0 then
          if vim.uv.hrtime() - started > 10000000000 then
            vim.notify("IntelliJ LSP: shared server did not stop; corrupt index not deleted", vim.log.levels.ERROR, { title = "Java" })
            return
          end
          vim.defer_fn(resume, 100)
          return
        end
      elseif config.system_path then
        local owner = launch.system_path_owner(config.system_path)
        if owner and owner ~= vim.uv.os_getpid() then
          vim.notify("IntelliJ LSP: cache owned by another Neovim; corrupt index not deleted", vim.log.levels.ERROR, { title = "Java" })
          return
        end
      end

      if vim.fn.delete(index_dir, "rf") ~= 0 then
        vim.notify("IntelliJ LSP: could not delete corrupt index: " .. index_dir, vim.log.levels.ERROR, { title = "Java" })
        return
      end

      local restart_opts = M.project_options(root, require("intellij-lsp").config)
      local restart_cfg = factory.config(root, restart_opts)
      local id
      for _, bufnr in ipairs(buffers) do
        if vim.api.nvim_buf_is_loaded(bufnr) then
          if not id then
            id = vim.lsp.start(restart_cfg, { bufnr = bufnr })
          else
            vim.lsp.buf_attach_client(bufnr, id)
          end
        end
      end
      if not id then
        vim.lsp.start(restart_cfg)
      end
    end
    resume()
  end)
  return true
end

function M.is_source_buffer(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  -- Diffview revision/index buffers can have buftype="" and filetype=java.
  -- Walking their virtual URI finds cwd's pom.xml as ".", yielding file://.
  -- Reject URI schemes, but retain Windows drive paths (C:/ or C:\).
  local virtual = name:match("^%a[%w+.-]*:") and not name:match("^%a:[/\\]")
  return vim.bo[bufnr].buftype == "" and name ~= "" and not virtual
end

function M.unavailable(action, step)
  vim.notify(action .. " is pending IntelliJ migration Step " .. step, vim.log.levels.WARN, { title = "Java" })
end

function M.project_options(root, opts)
  local cfg = vim.deepcopy(opts)
  if not cfg.build_tool and vim.uv.fs_stat(root .. "/pom.xml") then
    for _, name in ipairs({ "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts", "gradlew" }) do
      if vim.uv.fs_stat(root .. "/" .. name) then
        cfg.build_tool = "maven"
        break
      end
    end
  end
  return cfg
end

local SEMANTIC_TOKEN_METHODS = {
  ["textDocument/semanticTokens/full"] = true,
  ["textDocument/semanticTokens/range"] = true,
}

--- Clamp semantic token lengths that run past the end of their line.
--- intellij-server emits 0x1fffffff (536,870,911) end-of-line sentinels for
--- multi-line Java types, which makes Neovim's vim.lsp.semantic_tokens loop
--- hundreds of millions of times past EOF without yielding.
function M.clamp_semantic_tokens(result, bufnr, client_id)
  if type(result) ~= "table" or type(result.data) ~= "table" then
    return
  end
  if not bufnr or not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then
    return
  end
  local client = client_id and vim.lsp.get_client_by_id(client_id) or nil
  local encoding = (client and client.offset_encoding) or "utf-16"
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local data = result.data
  local line, start_char = 0, 0
  for i = 1, #data, 5 do
    local delta_line = data[i]
    local delta_start = data[i + 1]
    local len = data[i + 2]
    if not (delta_line and delta_start and len) then
      break
    end
    line = line + delta_line
    start_char = delta_line == 0 and (start_char + delta_start) or delta_start
    local buf_line = lines[line + 1] or ""
    if start_char + len > #buf_line then
      local line_len = vim.str_utfindex(buf_line, encoding)
      if start_char + len > line_len then
        data[i + 2] = math.max(0, line_len - start_char)
      end
    end
  end
end

function M.install_semantic_tokens_clamp(client)
  if type(client) ~= "table" or client._custom_semantic_tokens_clamp then
    return
  end
  client._custom_semantic_tokens_clamp = true
  local orig_request = client.request
  client.request = function(self, method, params, handler, bufnr, ...)
    if not SEMANTIC_TOKEN_METHODS[method] then
      return orig_request(self, method, params, handler, bufnr, ...)
    end
    local h = handler or (self.handlers and self.handlers[method]) or vim.lsp.handlers[method]
    if not h then
      return orig_request(self, method, params, handler, bufnr, ...)
    end
    return orig_request(self, method, params, function(err, result, ctx, ...)
      M.clamp_semantic_tokens(result, ctx and ctx.bufnr or bufnr or 0, self.id)
      return h(err, result, ctx, ...)
    end, bufnr, ...)
  end
end

function M.setup(opts)
  vim.lsp.enable("jdtls", false)
  local plugin = require("intellij-lsp")
  vim.api.nvim_create_user_command("JavaInfo", function()
    local client = vim.lsp.get_clients({ bufnr = 0, name = "intellij" })[1]
    local cfg = plugin.config
    local status, detail = require("intellij-lsp.server_download").status(cfg)
    local server = cfg.server_path or (status == "cached" and detail)
    local consent = server and require("intellij-lsp.consent").resolve(cfg, require("intellij-lsp.launch").server_root(server))
    local progress = require("intellij-lsp.status")
    local state = client and (progress.describe(progress.get(client.id)) or "idle") or "unavailable"
    local lines = {
      "backend: IntelliJ LSP (JDTLS disabled)",
      "EULA accepted: " .. tostring(consent and consent.eula_accepted or false),
      "analysis JDK: " .. opts.default_sdk,
      "server bundle: " .. require("intellij-lsp.server_bundles").version,
      "server: " .. tostring(cfg.server_path or detail),
      "bundle status: " .. tostring(status),
      "client: " .. (client and (client.name .. " #" .. client.id) or "not attached"),
      "root: " .. tostring(client and client.config.root_dir),
      "state: " .. state,
      "initial import complete: " .. tostring(client and require("intellij-lsp.progress").is_ready(client.id) or false),
    }
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "JavaInfo" })
  end, { desc = "Show IntelliJ Java backend configuration" })

  -- An explicit opt-out keeps Java disabled; nil lets upstream ask for consent.
  if opts.accept_eula == false then
    plugin.config = opts
    return
  end

  local status = require("intellij-lsp.status")
  original_status_reset = original_status_reset or status.reset
  status.reset = function(client_id)
    -- Upstream's client on_exit runs in a fast event context and calls status.reset(),
    -- which reaches vim.fn.strdisplaywidth() via M._fit() and throws E5560.
    if vim.in_fast_event() then
      vim.schedule(function()
        original_status_reset(client_id)
      end)
      return
    end
    return original_status_reset(client_id)
  end
  local factory = require("intellij-lsp.client")
  original_find_root = original_find_root or factory.find_root
  factory.find_root = function(bufnr)
    if not M.is_source_buffer(bufnr) then
      return nil
    end
    return original_find_root(bufnr)
  end
  local editor_commands = require("intellij-lsp.extensions").EDITOR_COMMANDS
  editor_commands["editor.action.triggerSuggest"] = function()
    if vim.fn.mode():sub(1, 1) == "i" then
      require("blink.cmp").show()
    end
  end
  editor_commands["editor.action.rename"] = function()
    vim.lsp.buf.rename(nil, { name = "intellij", bufnr = vim.api.nvim_get_current_buf() })
  end
  original_config = original_config or factory.config
  factory.config = function(root, cfg, consent)
    cfg = M.project_options(root, cfg)
    local config = original_config(root, cfg, consent)
    config.capabilities = vim.tbl_deep_extend(
      "force",
      config.capabilities,
      require("blink.cmp").get_lsp_capabilities(),
      require("lsp-file-operations").default_capabilities()
    )
    local orig_cmd = config.cmd
    if type(orig_cmd) == "function" then
      config.cmd = function(dispatchers, cmd_cfg)
        local rpc = orig_cmd(dispatchers, cmd_cfg)
        if type(rpc) == "table" and type(rpc.request) == "function" then
          local orig_request = rpc.request
          rpc.request = function(method, params, callback, notify_reply_callback)
            if method == "initialize" and type(callback) == "function" then
              local wrapped_cb = function(init_err, result)
                if init_err and M.is_rocksdb_wal_error(init_err) and M.recover_corrupt_rocksdb(root, config) then
                  return
                end
                return callback(init_err, result)
              end
              return orig_request(method, params, wrapped_cb, notify_reply_callback)
            end
            return orig_request(method, params, callback, notify_reply_callback)
          end
        end
        return rpc
      end
    end
    local on_init = config.on_init
    config.on_init = function(client, result)
      rocksdb_recovered[vim.fs.normalize(root)] = nil
      local ret
      if on_init then
        ret = on_init(client, result)
      end
      M.install_semantic_tokens_clamp(client)
      return ret
    end
    local on_attach = config.on_attach
    config.on_attach = function(client, bufnr)
      on_attach(client, bufnr)
      -- Upstream enables built-in completion even with autotrigger=false.
      -- blink.cmp owns completion in this config.
      vim.lsp.completion.enable(false, client.id, bufnr)
    end
    return config
  end
  plugin.setup(opts)
  require("util.java_file_templates").setup()
end

return M
