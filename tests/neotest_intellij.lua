-- Maps IntelliJ runner (TeamCity service message) output onto Neotest positions.
local repo = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(repo)
local data = vim.fn.stdpath("data") .. "/lazy/"
for _, name in ipairs({ "neotest", "neotest-java", "nvim-nio", "plenary.nvim", "intellij-lsp.nvim", "nvim-dap" }) do
  vim.opt.runtimepath:append(data .. name)
end

local passed = 0
local function equal(actual, expected, label)
  assert(vim.deep_equal(actual, expected), label .. "\nactual: " .. vim.inspect(actual))
  passed = passed + 1
end

local Tree = require("neotest.types").Tree
local file = "/proj/src/test/java/demo/CalcTest.java"
local function position(type_, id, name)
  return { type = type_, id = id, name = name, path = file, range = { 0, 0, 1, 0 } }
end
local tree = Tree.from_list({
  position("file", file, "CalcTest.java"),
  {
    position("namespace", "demo.CalcTest", "CalcTest"),
    { position("test", "demo.CalcTest#addsOk()", "addsOk") },
    { position("test", "demo.CalcTest#failsOnPurpose()", "failsOnPurpose") },
    { position("test", "demo.CalcTest#positive()", "positive") },
    { position("test", "demo.CalcTest#skipped()", "skipped") },
    { position("test", "demo.CalcTest#neverRan()", "neverRan") },
  },
}, function(pos)
  return pos.id
end)

local function message(name, attributes)
  local parts = {}
  for _, pair in ipairs(attributes) do
    parts[#parts + 1] = pair[1] .. "='" .. pair[2] .. "'"
  end
  return "##teamcity[" .. name .. " " .. table.concat(parts, " ") .. "]"
end
local lines = {
  "[INFO] BUILD SUCCESS",
  message("testSuiteStarted", { { "name", "CalcTest" }, { "locationHint", "java:suite://demo.CalcTest" } }),
  message("testStarted", { { "name", "addsOk()" }, { "locationHint", "java:test://demo.CalcTest/addsOk" }, { "nodeId", "1" } }),
  message("testFinished", { { "name", "addsOk()" }, { "duration", "5" }, { "nodeId", "1" } }),
  message(
    "testStarted",
    { { "name", "failsOnPurpose()" }, { "locationHint", "java:test://demo.CalcTest/failsOnPurpose" }, { "nodeId", "2" } }
  ),
  message("testFailed", {
    { "name", "failsOnPurpose()" },
    { "message", "expected: <5> but was: <3>" },
    { "details", "org.opentest4j.AssertionFailedError: expected: <5> but was: <3>|n\tat demo.CalcTest.failsOnPurpose(CalcTest.java:13)" },
    { "nodeId", "2" },
  }),
  message("testFinished", { { "name", "failsOnPurpose()" }, { "duration", "3" }, { "nodeId", "2" } }),
  -- Parameterized invocations share one method; one failing case fails the method.
  message("testStarted", { { "name", "|[1|] 1" }, { "locationHint", "java:test://demo.CalcTest/positive(int)|[1|]" }, { "nodeId", "3" } }),
  message("testFinished", { { "name", "|[1|] 1" }, { "duration", "1" }, { "nodeId", "3" } }),
  message("testStarted", { { "name", "|[2|] 2" }, { "locationHint", "java:test://demo.CalcTest/positive(int)|[2|]" }, { "nodeId", "4" } }),
  message("testFinished", { { "name", "|[2|] 2" }, { "duration", "1" }, { "nodeId", "4" } }),
  message(
    "testIgnored",
    { { "name", "skipped()" }, { "locationHint", "java:test://demo.CalcTest/skipped" }, { "nodeId", "5" }, { "message", "disabled" } }
  ),
}
local output = vim.fn.tempname()
vim.fn.writefile(lines, output)

local nio = require("nio")
local results
local done, failure = false, nil
nio.run(function()
  local adapter = require("util.neotest_intellij").create()
  results = adapter.results({}, { code = 255, output = output }, tree)
end, function(ok, err)
  failure = not ok and err or nil
  done = true
end)
assert(
  vim.wait(10000, function()
    return done
  end),
  "results timed out"
)
assert(not failure, tostring(failure))

local function status(id)
  return results[id] and results[id].status
end
equal(status("demo.CalcTest#addsOk()"), "passed", "passing test")
equal(status("demo.CalcTest#failsOnPurpose()"), "failed", "failing test")
equal(results["demo.CalcTest#failsOnPurpose()"].short, "expected: <5> but was: <3>", "failure message")
equal(results["demo.CalcTest#failsOnPurpose()"].errors[1].line, 12, "failure line is 0-based from the stack trace")
equal(status("demo.CalcTest#positive()"), "passed", "parameterized invocations aggregate into the method")
equal(status("demo.CalcTest#skipped()"), "skipped", "ignored test")
equal(status("demo.CalcTest#neverRan()"), nil, "unreported test has no result")
equal(status("demo.CalcTest"), "failed", "namespace takes the worst child status")
equal(status(file), "failed", "file takes the worst child status")
equal(vim.fn.readfile(results["demo.CalcTest#addsOk()"].output)[1], "✓ addsOk()", "per-test output file")

-- A run that never reaches the tests (build error) fails the root with the reason.
local broken = vim.fn.tempname()
vim.fn.writefile({ "[ERROR] COMPILATION ERROR" }, broken)
local build_results
done, failure = false, nil
nio.run(function()
  local adapter = require("util.neotest_intellij").create()
  build_results = adapter.results({}, { code = 1, output = broken }, tree)
end, function(ok, err)
  failure = not ok and err or nil
  done = true
end)
assert(
  vim.wait(10000, function()
    return done
  end),
  "build failure results timed out"
)
assert(not failure, tostring(failure))
equal(build_results[file].status, "failed", "build failure fails the run root")
equal(build_results[file].output, broken, "build failure keeps the raw output")

-- Neotest session recognition keeps these launches out of the IntelliJ output panel.
local bridge = require("util.neotest_intellij")
equal(bridge.is_neotest_session({ config = { name = bridge.SESSION_PREFIX .. "demo.CalcTest" } }), true, "neotest session")
equal(bridge.is_neotest_session({ config = { name = "demo.Calc" } }), false, "ordinary session")

print(("IntelliJ Neotest results: %d assertions passed"):format(passed))
vim.cmd("qa!")
