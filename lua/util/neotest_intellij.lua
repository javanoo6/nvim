-- Neotest adapter for Java tests, executed through the IntelliJ language server.
--
-- Discovery, test-file detection and project roots come from neotest-java.
-- Execution follows IntelliJ's own test runner (server bundle 271 and later):
--   1. `intellij.jvm.resolveTestLaunch` turns test ids into the runner's main class,
--      arguments and jars.
--   2. A DAP launch through the plugin's `intellij_jvm` adapter (`tool = "java"`) lets the
--      server build the module, then run the runner on the plain JVM.
--   3. The runner prints TeamCity service messages; the plugin's own parser turns them
--      into per-test results, which are mapped onto Neotest positions here.
-- Bundles up to 263 offered `resolveLaunch`/`resolveBuildCommand` instead; 271 removed both.
local M = {}

-- One DAP session at a time: nvim-dap has a single active session.
local semaphore

local SESSION_PREFIX = "neotest: "
M.SESSION_PREFIX = SESSION_PREFIX

function M.is_neotest_session(session)
  local name = session and session.config and session.config.name
  return type(name) == "string" and vim.startswith(name, SESSION_PREFIX)
end

local function request(client, name, args, bufnr)
  local nio = require("nio")
  local future = nio.control.future()
  vim.schedule(function()
    client:request("workspace/executeCommand", { command = name, arguments = args }, function(err, result)
      if err then
        future.set_error(err.message or vim.inspect(err))
      else
        future.set(result)
      end
    end, bufnr)
  end)
  return future.wait()
end

local function context(path)
  local nio = require("nio")
  nio.scheduler()
  local bufnr = vim.fn.bufadd(path)
  vim.fn.bufload(bufnr)
  vim.bo[bufnr].filetype = "java"
  local factory = require("intellij-lsp.client")
  local client = factory.find_ancestor_client(path)
  if not client then
    local root = assert(factory.find_root(bufnr), "No Java build root for tests")
    local id = vim.lsp.start(factory.config(root, require("intellij-lsp").config), { bufnr = bufnr })
    client = assert(vim.lsp.get_client_by_id(id))
  else
    vim.lsp.buf_attach_client(bufnr, client.id)
  end
  local deadline = vim.uv.hrtime() + 120000000000
  while not (client.initialized and require("intellij-lsp.progress").is_ready(client.id)) do
    assert(vim.uv.hrtime() < deadline, "IntelliJ test workspace import timed out; see :JavaInfo")
    nio.sleep(100)
  end
  return client, bufnr
end

--- "pkg.Class#method()" -> "pkg.Class", "method"
local function class_and_method(id)
  return id:match("^(.-)#([^%(]+)")
end

--- The server's runner ids: classes for namespace/file/dir runs, methods for single tests.
local function runner_ids(tree, group_tests)
  local root = tree:data()
  local seen, ids = {}, {}
  local function add(id)
    if not seen[id] then
      seen[id] = true
      ids[#ids + 1] = id
    end
  end
  if root.type == "test" then
    for _, pos in ipairs(group_tests) do
      local class, method = class_and_method(pos.id)
      assert(class and method, "Unsupported Java test node: " .. pos.id)
      add(class .. "#" .. method)
    end
  else
    for _, pos in ipairs(group_tests) do
      local class = class_and_method(pos.id)
      assert(class, "Unsupported Java test node: " .. pos.id)
      add(class)
    end
  end
  return ids
end

local function write_file(path, lines)
  local file = io.open(path, "w")
  if file then
    file:write(table.concat(lines, "\n"), "\n")
    file:close()
  end
end

local function read_file(path)
  if not path then
    return ""
  end
  local file = io.open(path, "r")
  if not file then
    return ""
  end
  local content = file:read("*a")
  file:close()
  return content
end

local function record_method_id(record)
  local class, method = (record.location or ""):match("^java:test://(.-)/(.+)$")
  if class then
    return class .. "#" .. method:gsub("[%(%[].*$", "")
  end
end

local function detail_line(record, path)
  local name = vim.fs.basename(path)
  for line_number in (record.details or ""):gmatch(name:gsub("%p", "%%%0") .. ":(%d+)") do
    return tonumber(line_number) - 1
  end
end

local function test_result(pos, list, output)
  local test_module = require("intellij-lsp.test")
  local nio = require("nio")
  local status = "passed"
  local lines, errors = {}, {}
  local all_skipped = true
  for _, record in ipairs(list) do
    if record.status ~= "skipped" then
      all_skipped = false
    end
    if record.status == "failed" or record.status == "interrupted" then
      status = "failed"
      local message = test_module._failure_text(record)
      errors[#errors + 1] = { message = message ~= "" and message or "Test failed", line = detail_line(record, pos.path) }
      lines[#lines + 1] = "✗ " .. record.name
      if message ~= "" then
        lines[#lines + 1] = "    " .. message:gsub("\n", "\n    ")
      end
      if record.details and record.details ~= "" then
        lines[#lines + 1] = record.details
      end
    elseif record.status == "skipped" then
      lines[#lines + 1] = "○ " .. record.name
    else
      lines[#lines + 1] = "✓ " .. record.name
    end
  end
  if status ~= "failed" and all_skipped then
    status = "skipped"
  end
  output = output or nio.fn.tempname()
  write_file(output, lines)
  return {
    status = status,
    short = status == "failed" and errors[1].message or nil,
    errors = #errors > 0 and errors or nil,
    output = output,
  }
end

local function live_results(tests)
  local positions = {}
  for _, pos in ipairs(tests) do
    local class, method = class_and_method(pos.id)
    local id = class .. "#" .. method
    positions[id] = positions[id] or {}
    table.insert(positions[id], pos)
  end

  local stopped, task
  local function stream(read_lines)
    local nio = require("nio")
    task = nio.current_task()
    local report = require("intellij-lsp.test")._report(function() end)
    local completed, records, outputs, changed = {}, {}, {}, {}
    local apply = report.message
    function report:message(message)
      apply(self, message)
      if message.name ~= "testFinished" and message.name ~= "testIgnored" then
        return
      end
      local attrs = message.attributes
      local key = attrs.nodeId or attrs.id or self.by_name[attrs.name or "?"]
      local record = self.tests[key]
      local id = record and record_method_id(record)
      if not id or not positions[id] then
        return
      end
      if not completed[record] then
        completed[record] = true
        records[id] = records[id] or {}
        table.insert(records[id], record)
      end
      changed[id] = true
    end

    return function()
      while not stopped do
        local lines = read_lines()
        if not lines then
          return
        end
        report:feed("stdout", table.concat(lines, "\n") .. "\n")
        if next(changed) then
          if vim.in_fast_event() then
            nio.scheduler()
          end
          local results = {}
          for id in pairs(changed) do
            for _, pos in ipairs(positions[id]) do
              local result = test_result(pos, records[id], outputs[pos.id])
              outputs[pos.id] = result.output
              results[pos.id] = result
            end
          end
          changed = {}
          return results
        end
      end
    end
  end

  local function stop()
    stopped = true
    -- Neotest's line iterator waits on its queue even after the DAP stream ends.
    if task then
      task.cancel()
    end
  end

  return stream, stop
end

--- Strategy: serialize launches, then reuse Neotest's DAP strategy.
local function dap_strategy(config, stop_stream)
  return function(spec, strategy_context)
    local nio = require("nio")
    semaphore = semaphore or nio.control.semaphore(1)
    semaphore.acquire()
    local ok, process = pcall(function()
      local launch_spec = vim.tbl_extend("force", spec, { strategy = vim.deepcopy(config) })
      return require("neotest.client.strategies.dap")(launch_spec, strategy_context)
    end)
    if not ok or not process then
      semaphore.release()
      error(ok and "Could not start the IntelliJ test launch" or process, 0)
    end
    local released = false
    local original_result = process.result
    process.result = function()
      local ok_result, code = pcall(original_result)
      if not released then
        released = true
        stop_stream()
        semaphore.release()
      end
      if not ok_result then
        error(code, 0)
      end
      return code
    end
    return process
  end
end

function M.create()
  local nio = require("nio")
  local adapter = require("neotest-java")({ disable_update_notifications = true }, {
    method_id_resolver = {
      resolve_complete_method_id = function(_, method)
        return method
      end,
    },
  })
  adapter.name = "neotest-intellij-java"

  adapter.build_spec = function(args)
    local groups = {}
    for _, pos in args.tree:iter() do
      if pos.type == "test" then
        local base = pos.path:match("^(.-)/src/test/") or vim.fs.dirname(pos.path)
        groups[base] = groups[base] or { path = pos.path, tests = {}, files = {} }
        groups[base].files[pos.path] = true
        table.insert(groups[base].tests, pos)
      end
    end
    local specs = {}
    for _, group in pairs(groups) do
      local client, bufnr = context(group.path)
      nio.scheduler()
      for path in pairs(group.files) do
        local test_buf = vim.fn.bufadd(path)
        vim.fn.bufload(test_buf)
        vim.api.nvim_buf_call(test_buf, function()
          vim.cmd("silent update")
        end)
      end
      local ids = runner_ids(args.tree, group.tests)
      local launches = request(client, "intellij.jvm.resolveTestLaunch", { { testIds = ids } }, bufnr)
      assert(type(launches) == "table" and #launches > 0, "The server found no test runner for " .. table.concat(ids, ", "))
      local debug_run = args.strategy == "dap"
      for _, launch in ipairs(launches) do
        assert(launch.mainClass, "The server returned a test launch without a main class")
        local config = {
          type = "intellij_jvm",
          request = "launch",
          name = SESSION_PREFIX .. (debug_run and "debug " or "") .. ids[1] .. (#ids > 1 and (" +" .. (#ids - 1)) or ""),
          mainClass = launch.mainClass,
          args = launch.args or {},
          file = vim.uri_to_fname(launch.file or vim.uri_from_fname(group.path)),
          additionalClassPaths = launch.runtimeClasspath or {},
          additionalModulePaths = launch.runtimeModulePath or {},
          tool = "java",
          noDebug = not debug_run,
          console = "internalConsole",
          intellijClientId = client.id,
        }
        local stream, stop_stream = live_results(group.tests)
        specs[#specs + 1] = {
          strategy = dap_strategy(config, stop_stream),
          stream = stream,
          context = { ids = ids, group = group.path },
        }
      end
    end
    assert(#specs > 0, "No runnable Java tests selected")
    return #specs == 1 and specs[1] or specs
  end

  adapter.results = function(_, result, tree)
    local test_module = require("intellij-lsp.test")
    local report = test_module._report(function() end)
    report:feed("stdout", read_file(result.output))
    local summary = report:finish(result.code)

    -- Records by class + method (parameterized invocations share a method).
    local records = {}
    for _, key in ipairs(report.order) do
      local record = report.tests[key]
      local id = record_method_id(record)
      if id then
        records[id] = records[id] or {}
        table.insert(records[id], record)
      end
    end

    local results = {}
    for _, pos in tree:iter() do
      if pos.type == "test" then
        local class, method = class_and_method(pos.id)
        local list = class and records[class .. "#" .. method]
        if list then
          results[pos.id] = test_result(pos, list)
        end
      end
    end

    -- Parents (and the run root) take the worst child status; with no child
    -- results the whole run failed before any test ran (build error, crash).
    local order = { failed = 3, skipped = 2, passed = 1 }
    local function summarize(node)
      local worst
      for _, child in ipairs(node:children()) do
        local data = child:data()
        local status = results[data.id] and results[data.id].status
        if data.type ~= "test" then
          status = summarize(child) or status
        end
        if status and (not worst or order[status] > order[worst]) then
          worst = status
        end
      end
      local data = node:data()
      if data.type ~= "test" and worst then
        results[data.id] = results[data.id] or { status = worst, output = result.output }
      end
      return worst
    end
    summarize(tree)
    local root = tree:data()
    if not results[root.id] then
      results[root.id] = { status = "failed", short = summary.text, output = result.output }
    end
    return results
  end

  return adapter
end

return M
