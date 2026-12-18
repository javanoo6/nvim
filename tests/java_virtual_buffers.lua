-- Exercise upstream startup and local reattachment without launching a server.
local repo = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(repo)
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/lazy/intellij-lsp.nvim")
local plugin = require("intellij-lsp")
local factory = require("intellij-lsp.client")
plugin.setup = function(opts)
  plugin.config = opts
end
require("util.java_file_templates").setup = function() end
require("util.java_intellij").setup({
  server_path = "/fixture/intellij-server/bin/intellij-server",
  accept_eula = true,
  region = "europe",
  data_sharing = "none",
})
require("util.java_workspace").setup()

local fixture = vim.fn.tempname()
vim.fn.mkdir(fixture .. "/src", "p")
vim.fn.writefile({ "<project/>" }, fixture .. "/pom.xml")
local cwd = vim.fn.getcwd()
vim.api.nvim_set_current_dir(fixture)
local starts, attaches = 0, 0
vim.lsp.start = function()
  starts = starts + 1
end
vim.lsp.buf_attach_client = function()
  attaches = attaches + 1
end
local passed = 0
local function equal(actual, expected, label)
  assert(vim.deep_equal(actual, expected), label .. ": " .. vim.inspect(actual))
  passed = passed + 1
end
local function buffer(name, buftype)
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_name(buf, name)
  vim.bo[buf].buftype = buftype
  vim.bo[buf].filetype = "java"
  return buf
end
local function run()
  for _, case in ipairs({
    { "diffview://" .. fixture .. "/.git/HEAD/src/Main.java", "nofile" },
    { "diffview://" .. fixture .. "/.git/:0:/src/Main.java", "" },
    { "fugitive://" .. fixture .. "/.git/0/src/Main.java", "" },
    { "jrt:/java.base/java/lang/String.java", "nofile" },
    { fixture .. "/src/Scratch.java", "nofile" },
  }) do
    local buf = buffer(case[1], case[2])
    equal(factory.find_root(buf), nil, "Virtual/non-file buffer has no project root")
    plugin._start_for_buffer(buf)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_exec_autocmds("BufEnter", { buffer = buf, group = "IntellijWorkspaceAttach" })
    equal({ starts, attaches }, { 0, 0 }, "Virtual buffer neither starts nor attaches IntelliJ")
    -- Even a client lookup returning a workspace must not attach snapshots.
    local lookup = factory.find_ancestor_client
    factory.find_ancestor_client = function()
      return { id = 123 }
    end
    vim.api.nvim_exec_autocmds("BufEnter", { buffer = buf, group = "IntellijWorkspaceAttach" })
    equal(attaches, 0, "Local guard precedes workspace lookup")
    factory.find_ancestor_client = lookup
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  local real = buffer(fixture .. "/src/Main.java", "")
  equal(factory.find_root(real), fixture, "Real Java file retains absolute Maven root")
  local config = factory.config
  factory.config = function(root)
    equal(root, fixture, "Real file startup receives project root")
    return {}
  end
  plugin._start_for_buffer(real)
  equal(starts, 1, "Real Java file starts IntelliJ normally")
  factory.config = config
  vim.api.nvim_buf_delete(real, { force = true })

  local library = buffer("jrt:/java.base/java/lang/Object.java", "nofile")
  vim.b[library].intellij_lsp_library_client = 456
  vim.lsp.get_client_by_id = function(id)
    return id == 456 and { id = id } or nil
  end
  plugin._start_for_buffer(library)
  equal(attaches, 1, "Upstream still attaches decompiled buffers to their owner")
  vim.api.nvim_buf_delete(library, { force = true })

  -- Semantic tokens: clamp 0x1fffffff end-of-line sentinels from intellij-server.
  local java_intellij = require("util.java_intellij")
  local st_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(st_buf, 0, -1, false, {
    "  private JsonNullable<",
    '      @Pattern(regexp = "ä")',
    "      > phone;",
  })
  local fake_client = {
    id = 0,
    handlers = {},
    request = function(_, method, _, h, b)
      local reply = method == "textDocument/semanticTokens/range" and { data = { 0, 10, 536870901, 1, 0 } }
        or {
          data = {
            0,
            2,
            7,
            15,
            0,
            0,
            8,
            536870901,
            1,
            0,
            1,
            0,
            536870911,
            1,
            0,
            1,
            6,
            1,
            1,
            0,
            5,
            0,
            536870911,
            1,
            0,
          },
        }
      h(nil, reply, { bufnr = b })
      return true, 1
    end,
  }
  java_intellij.install_semantic_tokens_clamp(fake_client)
  local got_full, got_range
  fake_client:request("textDocument/semanticTokens/full", {}, function(_, r)
    got_full = r
  end, st_buf)
  fake_client:request("textDocument/semanticTokens/range", {}, function(_, r)
    got_range = r
  end, st_buf)
  equal(got_full.data[3], 7, "In-bounds semantic token length preserved")
  equal(got_full.data[8], 13, "0x1ffffff5 sentinel clamped to remainder of line")
  equal(got_full.data[13], 28, "0x1fffffff sentinel clamped using UTF-16 line length")
  equal(got_full.data[18], 1, "Following in-bounds token preserved")
  equal(got_full.data[23], 0, "Past-EOF sentinel clamped to 0")
  equal(got_range.data[3], 13, "semanticTokens/range sentinel clamped too")
  vim.api.nvim_buf_delete(st_buf, { force = true })
end
local ok, err = xpcall(run, debug.traceback)
vim.api.nvim_set_current_dir(cwd)
vim.fn.delete(fixture, "rf")
if not ok then
  error(err)
end
print("Java virtual-buffer checks passed: " .. passed)
