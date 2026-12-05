-- Java launch glue on top of the IntelliJ server (bundle 271 and later).
--
-- The server builds the module and runs the program itself: the plugin sends one DAP launch naming
-- the main class and its file (see intellij-lsp.run). This module adds what the plugin does not:
-- saving the source before the launch, a readiness check with a clear message, the cursor-based
-- entry points, and output-panel policy (ordinary runs open it; debug and Neotest sessions do not).
local M = {}
local output = require("intellij-lsp.output")
local initialized = false
local commands_registered = false

local function fail(message)
  output.append("--- " .. message .. " ---", "DiagnosticError")
  output.open()
  vim.notify(message, vim.log.levels.ERROR, { title = "Java" })
end

function M.launch(main_class, uri, no_debug, opts)
  M.setup()
  opts = opts or {}
  local bufnr = vim.uri_to_bufnr(uri)
  local client = opts.client or require("intellij-lsp.client").find_ancestor_client(vim.uri_to_fname(uri))
  if not client or not client.initialized or not require("intellij-lsp.progress").is_ready(client.id) then
    fail("Java workspace is not ready; check :JavaInfo")
    return
  end
  -- The server compiles from disk, so a launch must not silently run the last saved version.
  local saved, save_err = pcall(vim.api.nvim_buf_call, bufnr, function()
    vim.cmd("silent update")
  end)
  if not saved then
    fail("Could not save Java source: " .. tostring(save_err))
    return
  end
  require("intellij-lsp.run").launch(main_class, uri, no_debug, { client = client, tool = opts.tool })
end

local function classes(symbols, result)
  for _, symbol in ipairs(symbols or {}) do
    if symbol.kind == vim.lsp.protocol.SymbolKind.Class then
      result[#result + 1] = symbol
    end
    classes(symbol.children, result)
  end
end

function M.at_cursor(no_debug, opts)
  local bufnr = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local client = vim.lsp.get_clients({ bufnr = bufnr, name = "intellij" })[1]
  if not client then
    fail("No IntelliJ client attached to this Java buffer")
    return
  end
  client:request("textDocument/documentSymbol", { textDocument = { uri = vim.uri_from_bufnr(bufnr) } }, function(err, symbols)
    if err or not symbols or not vim.api.nvim_buf_is_valid(bufnr) then
      fail("Could not find Java main class at the cursor")
      return
    end
    local candidates = {}
    classes(symbols, candidates)
    local main_class = require("intellij-lsp.run")._enclosing_class(bufnr, candidates, row)
    if not main_class then
      fail("Place the cursor inside the Java class to launch")
      return
    end
    vim.schedule(function()
      M.launch(main_class, vim.uri_from_bufnr(bufnr), no_debug, opts)
    end)
  end, bufnr)
end

function M.stop()
  M.setup()
  local run = require("intellij-lsp.run")
  local dap = require("dap")
  for _, session in pairs(dap.sessions()) do
    if run.owns(session) then
      run.stop()
      return
    end
  end
  vim.notify("No IntelliJ Java session to stop", vim.log.levels.INFO)
end

function M.register_commands()
  if commands_registered then
    return
  end
  commands_registered = true
  -- Upstream's lens handler calls its own launch; route it through ours to save the buffer first.
  vim.lsp.commands["intellij.jvm.runMain"] = function(cmd, ctx)
    local args = (cmd.arguments or {})[1] or {}
    if args.mainClass then
      M.launch(args.mainClass, args.uri or vim.uri_from_bufnr(0), args.noDebug ~= false, {
        client = ctx and ctx.client_id and vim.lsp.get_client_by_id(ctx.client_id) or nil,
        tool = args.tool,
      })
    end
  end
  vim.api.nvim_create_user_command("IntellijLspDebug", function()
    M.at_cursor(false)
  end, { desc = "Debug Java class at cursor" })
  vim.api.nvim_create_user_command("IntellijLspDebugStop", M.stop, { desc = "Stop Java build/program" })
end

function M.setup()
  if initialized then
    return
  end
  initialized = true
  local run = require("intellij-lsp.run")
  -- Registers the intellij_jvm adapter, the lens command, :IntellijLspRun/:IntellijLspRunStop and
  -- the panel's stop key.
  run.setup()
  local dap = require("dap")
  local is_neotest = require("util.neotest_intellij").is_neotest_session

  -- Upstream appends every owned session's output to its panel. Neotest sessions carry the runner's
  -- service messages, which the Neotest adapter parses itself.
  local append = dap.listeners.after.event_output["intellij-lsp.run"]
  if append then
    dap.listeners.after.event_output["intellij-lsp.run"] = function(session, body)
      if not is_neotest(session) then
        append(session, body)
      end
    end
  end
  -- Upstream opens its output panel for every adapter's first output event. Debug sessions already
  -- have the shared DAP Console; only normal Java runs need the separate IntelliJ output window.
  local open_output = dap.listeners.before.event_output["intellij-lsp.run.panel"]
  dap.listeners.before.event_output["intellij-lsp.run.panel"] = function(session, body)
    if session.config.type == "intellij_jvm" and session.config.noDebug == true and not is_neotest(session) and open_output then
      open_output(session, body)
    end
  end
  run.run_at_cursor = M.at_cursor
  -- Re-apply our runMain override because run.setup() registers upstream's handler.
  commands_registered = false
  M.register_commands()
end

return M
