-- Regression checks for newly added plugins, snacks UI replacement, and lazy-load contracts.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)
local lazy_root = vim.fn.stdpath("data") .. "/lazy/"
for _, name in ipairs({
  "which-key.nvim",
  "snacks.nvim",
  "lazydev.nvim",
  "SchemaStore.nvim",
  "nvim-ts-autotag",
  "nvim-highlight-colors",
  "nvim-treesitter",
  "nvim-treesitter-context",
  "overseer.nvim",
  "treesj",
  "blink.cmp",
  "LuaSnip",
}) do
  vim.opt.rtp:append(lazy_root .. name)
end

vim.g.mapleader = " "
vim.notify = function() end
require("util.input").setup()

local checks = 0
local function check(condition, message)
  assert(condition, message)
  checks = checks + 1
end

local function find_spec(specs, repo)
  for _, spec in ipairs(specs) do
    if spec[1] == repo then
      return spec
    end
  end
end

local function press(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), "mtx", false)
  vim.wait(80, function()
    return false
  end)
end

local ok, err = xpcall(function()
  -- 1. Static spec and lazy-loading regression guards.
  local intellij_spec = require("plugins.intellij-lsp")
  check(intellij_spec.dependencies == nil, "intellij-lsp does not eagerly depend on dap or file-operations")

  local editor_specs = require("plugins.editor")
  local lfo_spec = find_spec(editor_specs, "antosha417/nvim-lsp-file-operations")
  check(lfo_spec and lfo_spec.lazy == true, "nvim-lsp-file-operations stays lazy")
  check(not vim.tbl_contains(lfo_spec.dependencies or {}, "nvim-neo-tree/neo-tree.nvim"), "lsp-file-operations does not pull neo-tree")

  local mason_specs = require("plugins.mason")
  local mti_spec = find_spec(mason_specs, "WhoIsSethDaniel/mason-tool-installer.nvim")
  check(mti_spec and mti_spec.event == "VeryLazy", "mason-tool-installer defers to VeryLazy")

  local projects_spec = find_spec(require("plugins.projects"), "ahmedkhalf/project.nvim")
  check(
    projects_spec and projects_spec.event == "VeryLazy" and projects_spec.dependencies == nil,
    "project.nvim defers without pulling telescope"
  )

  local lsp_specs = require("plugins.lsp")
  check(lsp_specs[1][1] == "neovim/nvim-lspconfig", "nvim-lspconfig stays first spec in plugins.lsp")
  check(not vim.tbl_contains(lsp_specs[1].dependencies or {}, "j-hui/fidget.nvim"), "fidget.nvim stays removed")
  local lazydev_spec = find_spec(lsp_specs, "folke/lazydev.nvim")
  check(lazydev_spec and lazydev_spec.ft == "lua", "lazydev.nvim lazy-loads on lua")
  local schemastore_spec = find_spec(lsp_specs, "b0o/SchemaStore.nvim")
  check(schemastore_spec and schemastore_spec.lazy == true, "SchemaStore.nvim stays lazy")

  local ui_specs = require("plugins.ui")
  check(find_spec(ui_specs, "stevearc/dressing.nvim") == nil, "dressing.nvim stays removed")
  check(find_spec(ui_specs, "lukas-reineke/indent-blankline.nvim") == nil, "indent-blankline.nvim stays removed")
  check(find_spec(ui_specs, "rcarriga/nvim-notify") == nil, "nvim-notify stays removed")
  check(vim.uv.fs_stat(root .. "/lua/plugins/terminal.lua") == nil, "toggleterm.nvim spec stays removed")
  local snacks_spec = find_spec(ui_specs, "folke/snacks.nvim")
  check(
    snacks_spec
      and snacks_spec.lazy == false
      and snacks_spec.opts.indent.enabled
      and snacks_spec.opts.notifier.enabled
      and snacks_spec.opts.terminal.shell == "zsh"
      and snacks_spec.opts.input.enabled
      and snacks_spec.opts.picker.ui_select,
    "snacks owns indent, notifier, terminal, ui.input, and ui.select"
  )
  local hicolors_spec = find_spec(ui_specs, "brenoprata10/nvim-highlight-colors")
  check(
    hicolors_spec
      and type(hicolors_spec.ft) == "table"
      and vim.tbl_contains(hicolors_spec.ft, "css")
      and vim.tbl_contains(hicolors_spec.ft, "lua"),
    "nvim-highlight-colors scopes lazy-loading to color-bearing filetypes"
  )

  local coding_specs = require("plugins.coding")
  local autotag_spec = find_spec(coding_specs, "windwp/nvim-ts-autotag")
  check(autotag_spec and autotag_spec.event == "InsertEnter", "nvim-ts-autotag defers to InsertEnter")
  local treesj_spec = find_spec(coding_specs, "Wansmer/treesj")
  check(treesj_spec and treesj_spec.opts.use_default_keymaps == false and #treesj_spec.keys >= 2, "treesj lazy-loads on custom keys")

  local ts_specs = require("plugins.treesitter")
  local ts_to_spec = find_spec(ts_specs, "nvim-treesitter/nvim-treesitter-textobjects")
  check(ts_to_spec and ts_to_spec.event == "LazyFile", "nvim-treesitter-textobjects defers to LazyFile")
  local ts_ctx_spec = find_spec(ts_specs, "nvim-treesitter/nvim-treesitter-context")
  check(ts_ctx_spec and ts_ctx_spec.event == "LazyFile", "nvim-treesitter-context defers to LazyFile")

  local overseer_spec = require("plugins.overseer")
  check(overseer_spec[1] == "stevearc/overseer.nvim" and #overseer_spec.keys >= 4, "overseer.nvim spec defines task keymaps")

  local completion_specs = require("plugins.completion")
  check(find_spec(completion_specs, "hrsh7th/nvim-cmp") == nil, "nvim-cmp stays removed")
  local luasnip_spec = find_spec(completion_specs, "L3MON4D3/LuaSnip")
  check(luasnip_spec and luasnip_spec.lazy == true, "LuaSnip stays lazy")
  local blink_spec = find_spec(completion_specs, "saghen/blink.cmp")
  check(
    blink_spec
      and blink_spec.opts.snippets.preset == "luasnip"
      and blink_spec.opts.sources.providers.lazydev.module == "lazydev.integrations.blink"
      and blink_spec.opts.completion.accept.auto_brackets.enabled == true,
    "blink.cmp owns completion, LuaSnip preset, lazydev provider, and auto-brackets"
  )

  -- 2. SchemaStore.nvim runtime check.
  local schemastore = require("schemastore")
  check(#schemastore.json.schemas() > 100, "SchemaStore provides JSON schemas")
  check(vim.tbl_count(schemastore.yaml.schemas()) > 100, "SchemaStore provides YAML schemas")

  -- 3. lazydev.nvim runtime setup check.
  require("lazydev").setup(lazydev_spec.opts)
  check(package.loaded.lazydev ~= nil, "lazydev.nvim sets up cleanly")

  -- 4. nvim-highlight-colors runtime highlight check.
  local hicolors = require("nvim-highlight-colors")
  hicolors.setup(hicolors_spec.opts)
  vim.cmd("enew")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'local green = "#98c379"', 'local red = "#e06c75"' })
  hicolors.turnOn()
  vim.wait(80)
  local hc_ns = vim.api.nvim_get_namespaces()["nvim-highlight-colors"]
  local marks = hc_ns and vim.api.nvim_buf_get_extmarks(0, hc_ns, 0, -1, {}) or {}
  check(#marks >= 2, "nvim-highlight-colors renders hex swatches")

  -- 5. nvim-ts-autotag runtime auto-close check.
  require("nvim-ts-autotag").setup(autotag_spec.opts)
  vim.cmd("enew!")
  vim.bo.filetype = "html"
  vim.treesitter.start(0, "html")
  vim.api.nvim_feedkeys("i<div>" .. vim.keycode("<Esc>"), "tx", false)
  vim.wait(100)
  check(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == "<div></div>", "nvim-ts-autotag closes HTML tags")

  -- 6. Register which-key + plugin keys to verify English and Russian layout triggers.
  vim.keymap.set("n", " ", "<Nop>")
  local wk_spec = find_spec(ui_specs, "folke/which-key.nvim")
  wk_spec.config(nil, wk_spec.opts)

  vim.cmd("runtime plugin/treesitter-context.lua")
  local ts_ctx = require("treesitter-context")
  ts_ctx.setup(ts_ctx_spec.opts)
  for _, key in ipairs(ts_ctx_spec.keys) do
    vim.keymap.set("n", key[1], key[2], { desc = key.desc })
  end
  local ctx_before = ts_ctx.enabled()
  press(" uc")
  check(ts_ctx.enabled() ~= ctx_before, "English <leader>uc toggles treesitter-context")
  press(" гс")
  check(ts_ctx.enabled() == ctx_before, "Russian <leader>гс toggles treesitter-context")

  -- 7. overseer.nvim runtime toggle (EN + RU) and task execution check.
  local overseer = require("overseer")
  overseer.setup(overseer_spec.opts)
  for _, key in ipairs(overseer_spec.keys) do
    vim.keymap.set("n", key[1], key[2], { desc = key.desc })
  end
  vim.cmd("enew!")
  vim.bo.filetype = "lua"
  press(" Tt")
  check(vim.bo.filetype == "OverseerList", "English <leader>Tt opens OverseerList")
  press(" Ее")
  check(vim.bo.filetype == "lua", "Russian <leader>Ее closes OverseerList")

  local task_status
  local task = overseer.new_task({ cmd = { "sh", "-c", "echo audit_ok" } })
  task:subscribe("on_complete", function(_, status)
    task_status = status
  end)
  task:start()
  vim.wait(3000, function()
    return task_status ~= nil
  end)
  check(task_status == "SUCCESS", "Overseer runs shell task to SUCCESS")

  -- 8. snacks.nvim vim.ui.input, vim.ui.select, notifier, and terminal replacement checks.
  require("snacks").setup(snacks_spec.opts)
  for _, key in ipairs(snacks_spec.keys) do
    vim.keymap.set(key.mode or "n", key[1], key[2], { desc = key.desc })
  end
  local input_val
  vim.ui.input({ prompt = "Rename: ", default = "foo" }, function(val)
    input_val = val
  end)
  vim.wait(120)
  check(vim.bo.filetype == "snacks_input", "vim.ui.input uses snacks_input")
  vim.api.nvim_feedkeys(vim.keycode("<CR>"), "tx", false)
  vim.wait(120)
  check(input_val == "foo", "snacks_input returns entered text")

  local selected
  vim.ui.select({ "first", "second", "third" }, { prompt = "Ring history> " }, function(item)
    selected = item
  end)
  vim.wait(200)
  check(vim.bo.filetype == "snacks_picker_input", "vim.ui.select uses snacks_picker")
  local picker = require("snacks").picker.get()[1]
  check(picker ~= nil, "snacks picker instance is active")
  picker:action("list_down")
  picker:action("confirm")
  vim.wait(120)
  check(selected == "second", "snacks picker selects navigated item")

  local term = require("snacks").terminal.toggle({ "sh", "-c", "sleep 5" })
  vim.wait(120)
  check(term and term:valid() and vim.bo[term.buf].filetype == "snacks_terminal", "snacks terminal opens floating terminal")
  check(vim.fn.maparg("<A-c>", "t", false, true).desc == "Hide terminal", "snacks terminal maps English <A-c>")
  check(vim.fn.maparg("<A-с>", "t", false, true).rhs == "<A-c>", "snacks terminal maps Russian <A-с>")
  term:close()

  -- 9. treesj split/join runtime check (EN + RU).
  local treesj = require("treesj")
  treesj.setup(treesj_spec.opts)
  for _, key in ipairs(treesj_spec.keys) do
    vim.keymap.set("n", key[1], key[2], { desc = key.desc })
  end
  vim.cmd("enew!")
  vim.bo.filetype = "lua"
  vim.treesitter.start(0, "lua")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "local t = { a = 1, b = 2 }" })
  vim.api.nvim_win_set_cursor(0, { 1, 13 })
  press(" cj")
  check(vim.api.nvim_buf_line_count(0) > 1, "English <leader>cj splits Lua table")
  press(" со")
  check(vim.api.nvim_buf_line_count(0) == 1, "Russian <leader>со joins Lua table")

  -- 10. blink.cmp and custom LuaSnip main snippets runtime check.
  luasnip_spec.config()
  local luasnip = require("luasnip")
  for _, ft in ipairs({ "java", "go", "python" }) do
    local snips = luasnip.get_snippets(ft)
    local has_main = false
    for _, s in ipairs(snips or {}) do
      if s.trigger == "main" then
        has_main = true
      end
    end
    check(has_main, "LuaSnip retains custom main snippet for " .. ft)
  end
  local blink = require("blink.cmp")
  blink.setup(blink_spec.opts)
  local caps = blink.get_lsp_capabilities()
  check(
    caps and caps.textDocument and caps.textDocument.completion and caps.textDocument.completion.completionItem.snippetSupport == true,
    "blink.cmp provides LSP completion capabilities with snippetSupport"
  )
end, debug.traceback)

if not ok then
  vim.api.nvim_err_writeln(err)
  vim.cmd("cquit 1")
end

print("PASS: " .. checks .. " audit plugin regression checks")
vim.cmd("qa!")
