-- ./lua/plugins/formatting.lua

-- Formatting: conform.nvim configuration
local format_skip_notices = {}
local rubocop_availability = {}

local function notify_format_skipped_for_errors(bufnr, error_count)
  local changedtick = vim.b[bufnr].changedtick or 0
  local last_notice = format_skip_notices[bufnr]
  if last_notice and last_notice.changedtick == changedtick and last_notice.error_count == error_count then
    return
  end

  format_skip_notices[bufnr] = {
    changedtick = changedtick,
    error_count = error_count,
  }

  local message = string.format("Format on save skipped: %d diagnostic error(s)", error_count)
  vim.notify(message, vim.log.levels.WARN, { title = "Conform" })
end

local standalone_filetypes = require("util.format").standalone_filetypes
local formatters_by_ft = {
  astro = { "prettier_astro" },
  c = { "cpp_clang_format", lsp_format = "never" },
  cpp = { "cpp_clang_format", lsp_format = "never" },
  css = { "prettier" },
  lua = { "stylua" },
  go = { "gofumpt", "goimports-reviser", "golines" },
  ruby = { "rubocop_rvm" },
  javascript = { "prettier" },
  javascriptreact = { "prettier" },
  typescript = { "prettier" },
  typescriptreact = { "prettier" },
}
for ft in pairs(standalone_filetypes) do
  formatters_by_ft[ft] = { "idea_formatter", lsp_format = "never" }
end

local function ruby_rubocop_command(ctx)
  local ruby = require("util.ruby")
  local root = ruby.root_dir(ctx.filename)
  local gemfile = ruby.bundle_gemfile_for(ctx.filename)
  local command = gemfile and "bundle exec rubocop" or "rubocop"

  return ruby.rvm_script(command .. ' -x --force-exclusion "$@"', { root = root, gemfile = gemfile })
end

local function ruby_rubocop_probe_info(filename)
  local ruby = require("util.ruby")
  local root = ruby.root_dir(filename)
  local gemfile = ruby.bundle_gemfile_for(filename)
  local command = gemfile and "bundle exec rubocop" or "rubocop"
  local key = table.concat({ root or "", gemfile or "", command }, "\n")
  local script = ruby.rvm_script(command .. " --version >/dev/null 2>&1", { root = root, gemfile = gemfile })
  return key, script
end

local function warm_ruby_rubocop_availability(filename)
  if not filename or filename == "" then
    return
  end
  if vim.fn.executable("zsh") ~= 1 or vim.fn.filereadable(vim.env.HOME .. "/.rvm/scripts/rvm") ~= 1 then
    return
  end

  local key, script = ruby_rubocop_probe_info(filename)
  if rubocop_availability[key] ~= nil then
    return
  end

  -- Mark pending so concurrent FileType events do not spawn duplicate probes.
  rubocop_availability[key] = "pending"
  vim.system({ "zsh", "-lc", script }, {}, function(result)
    rubocop_availability[key] = result.code == 0
  end)
end

local function ruby_rubocop_available(ctx)
  local key, script = ruby_rubocop_probe_info(ctx.filename)

  if type(rubocop_availability[key]) == "boolean" then
    return rubocop_availability[key]
  end

  vim.fn.system({ "zsh", "-lc", script })
  rubocop_availability[key] = vim.v.shell_error == 0

  return rubocop_availability[key]
end

local function format_on_save_timeout(bufnr)
  local ft = vim.bo[bufnr].filetype
  if standalone_filetypes[ft] or ft == "ruby" or ft == "astro" or ft == "c" or ft == "cpp" then
    return 10000
  end

  return 500
end

return {
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = {
      "ConformInfo",
      "FormatterInfo",
      "FormatEnable",
      "FormatDisable",
      "FormatDir",
      "FormatDirPick",
      "FormatDirCancel",
      "FormatterDaemonStop",
    },
    keys = {
      {
        "<leader>cf",
        function()
          require("util.format").format(0)
        end,
        mode = { "n", "v" },
        desc = "Format",
      },
      {
        "<leader>cF",
        "<cmd>FormatDirPick<cr>",
        desc = "Format current dir or prompt",
      },
    },
    opts = {
      formatters = {
        cpp_clang_format = require("util.cpp_toolchain").formatter(),
        prettier_astro = {
          inherit = "prettier",
          prepend_args = function(_, ctx)
            local root = vim.fs.root(ctx.dirname, function(name, path)
              return name == "node_modules" and vim.uv.fs_stat(path .. "/node_modules/prettier-plugin-astro/dist/index.js") ~= nil
            end)
            local base = root and (root .. "/node_modules") or (vim.fn.stdpath("data") .. "/astro-formatter/node_modules")
            return { "--plugin", base .. "/prettier-plugin-astro/dist/index.js" }
          end,
        },
        -- Our standalone formatter is more capable than the pinned LSP formatter
        -- for Java cleanup and the demonstrated non-Java formatting routes.
        -- Capability                 | Standalone jar       | LSP 263.6379.0
        -- Java formatting            | Yes                  | Yes
        -- Optimize Java imports      | Yes                  | Yes (separate command)
        -- Rearrange Java members     | Yes                  | Unavailable
        -- Markdown / XML formatting  | Verified in baseline | Unavailable
        -- Python / YAML / JSON / TOML| Bundled in 0.0.7     | Unavailable
        -- Bash / Zsh                 | Bundled shfmt        | Unavailable
        idea_formatter = {
          command = "java",
          args = function(_, ctx)
            local args = {
              "-jar",
              vim.fn.stdpath("config") .. "/intellij-code-formatter/formatter-cli/target/formatter-cli-full.jar",
              "--format",
            }
            -- Range formatting uses Conform's filtered edits; keep cleanup out of it.
            if not ctx.range then
              vim.list_extend(args, { "--optimize-imports", "--rearrange" })
            end
            vim.list_extend(args, { "--editorconfig", vim.fn.stdpath("config") .. "/.editorconfig", "$FILENAME" })
            return args
          end,
          stdin = false,
        },
        ["goimports-reviser"] = {
          command = "goimports-reviser",
          args = { "-output", "stdout", "$FILENAME" },
          stdin = false,
        },
        golines = {
          command = "golines",
          args = { "--max-len", "120", "--base-formatter", "gofumpt" },
        },
        rubocop_rvm = {
          command = "zsh",
          args = function(_, ctx)
            return {
              "-lc",
              ruby_rubocop_command(ctx),
              "rubocop-format",
              "$FILENAME",
            }
          end,
          cwd = function(_, ctx)
            return require("util.ruby").root_dir(ctx.filename)
          end,
          condition = function(_, ctx)
            return vim.fn.executable("zsh") == 1
              and vim.fn.filereadable(vim.env.HOME .. "/.rvm/scripts/rvm") == 1
              and ruby_rubocop_available(ctx)
          end,
          exit_codes = { 0, 1 },
          stdin = false,
        },
      },
      formatters_by_ft = formatters_by_ft,
      format_on_save = function(bufnr)
        if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
          return
        end
        if vim.bo[bufnr].filetype == "go" then
          return
        end

        -- Skip formatting if there are diagnostic errors
        local diagnostics = vim.diagnostic.get(bufnr, { severity = vim.diagnostic.severity.ERROR })
        if #diagnostics > 0 then
          notify_format_skipped_for_errors(bufnr, #diagnostics)
          return
        end

        format_skip_notices[bufnr] = nil
        local opts, err = require("util.format").options(bufnr, { timeout_ms = format_on_save_timeout(bufnr) })
        if err then
          vim.notify(err, vim.log.levels.WARN, { title = "Formatting" })
        end
        return opts
      end,
    },
    config = function(_, opts)
      local conform = require("conform")
      conform.setup(opts)

      vim.api.nvim_create_user_command("FormatterDaemonStop", function()
        local script = vim.fn.stdpath("config") .. "/stop-formatter-daemons.sh"
        vim.system({ script }, { text = true }, function(result)
          vim.schedule(function()
            local message = vim.trim((result.stdout or "") .. (result.stderr or ""))
            vim.notify(message, result.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR, { title = "Formatter" })
          end)
        end)
      end, { desc = "Stop all formatter daemons for the current user" })

      vim.api.nvim_create_user_command("FormatDisable", function(args)
        if args.bang then
          vim.b.disable_autoformat = true
        else
          require("util.preferences").set("autoformat", false)
        end
      end, { bang = true, desc = "Disable format on save" })

      vim.api.nvim_create_user_command("FormatEnable", function()
        vim.b.disable_autoformat = false
        require("util.preferences").set("autoformat", true)
      end, { desc = "Enable format on save" })

      require("util.format_dir").register_commands(conform, opts.formatters_by_ft or {})

      vim.api.nvim_create_autocmd("FileType", {
        group = require("util").augroup("ruby_rubocop_probe"),
        pattern = "ruby",
        callback = function(event)
          warm_ruby_rubocop_availability(vim.api.nvim_buf_get_name(event.buf))
        end,
      })
    end,
  },
}
