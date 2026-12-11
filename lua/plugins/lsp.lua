-- ./lua/plugins/lsp.lua

-- LSP: Language Server Protocol configuration
return {
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    cmd = {
      "PyrightInfo",
      "CppToolchain",
      "CppToolchainInfo",
    },
    keys = {
      { "<leader>ct", "<cmd>CppToolchain<cr>", desc = "C/C++ toolchain" },
    },
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "saghen/blink.cmp",
      "antosha417/nvim-lsp-file-operations",
    },
    config = function()
      local map = require("util").map
      local inlay_hints = require("util.inlay_hints")
      local lsp_rename = require("util.lsp_rename")
      local ruby = require("util.ruby")
      inlay_hints.setup()
      local function resolve_pyright_cmd()
        local exepath = vim.fn.exepath("pyright-langserver")
        if exepath ~= "" then
          return { exepath, "--stdio" }, exepath
        end

        local mason_bin = vim.fn.stdpath("data") .. "/mason/bin/pyright-langserver"
        if vim.fn.executable(mason_bin) == 1 then
          return { mason_bin, "--stdio" }, mason_bin
        end

        return { "pyright-langserver", "--stdio" }, nil
      end

      vim.api.nvim_create_user_command("PyrightInfo", function()
        local cmd, resolved = resolve_pyright_cmd()
        local lines = {
          "Pyright command: " .. table.concat(cmd, " "),
          "Resolved binary: " .. (resolved or "<not found>"),
          "exepath('pyright-langserver'): " .. vim.fn.exepath("pyright-langserver"),
          "node: " .. vim.fn.exepath("node"),
          "PATH: " .. (vim.env.PATH or ""),
        }
        vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "PyrightInfo" })
      end, { desc = "Show resolved Pyright command info" })

      local function show_lsp_info()
        if vim.fn.exists(":LspInfo") == 2 then
          vim.cmd("LspInfo")
          return
        end

        vim.cmd("checkhealth vim.lsp")
      end

      local function open_lsp_log()
        local log_path = vim.lsp.log.get_filename()
        if not log_path or log_path == "" then
          vim.notify("LSP log path is unavailable", vim.log.levels.WARN)
          return
        end

        vim.cmd.edit(vim.fn.fnameescape(log_path))
      end

      vim.diagnostic.config({
        virtual_text = false,
        signs = true,
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          border = "rounded",
          source = true,
        },
      })
      vim.lsp.handlers["textDocument/hover"] = function(err, result, ctx, config)
        config = vim.tbl_extend("force", config or {}, { border = "rounded" })
        return vim.lsp.handlers.hover(err, result, ctx, config)
      end
      vim.lsp.handlers["textDocument/signatureHelp"] = function(err, result, ctx, config)
        config = vim.tbl_extend("force", config or {}, { border = "rounded" })
        return vim.lsp.handlers.signature_help(err, result, ctx, config)
      end

      vim.api.nvim_create_autocmd("LspAttach", {
        group = require("util").augroup("lsp_attach"),
        callback = function(event)
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          lsp_rename.attach(client)
          local opts = { buffer = event.buf }

          -- Register LSP keymaps in which-key (buffer-local, only shown in LSP buffers)
          require("which-key").add({
            { "gd", desc = "Goto Definitions", buffer = event.buf },
            { "gR", desc = "Goto References", buffer = event.buf },
            { "gy", desc = "Goto Type Definitions", buffer = event.buf },
            { "gI", desc = "Goto Implementations", buffer = event.buf },
            { "gD", desc = "Goto Declaration", buffer = event.buf },
            { "K", desc = "Hover", buffer = event.buf },
            { "gK", desc = "Signature Help", buffer = event.buf },
          })

          -- Glance
          map("n", "gd", "<cmd>Glance definitions<cr>", vim.tbl_extend("force", opts, { desc = "Goto Definitions" }))
          map("n", "gR", "<cmd>Glance references<cr>", vim.tbl_extend("force", opts, { desc = "Goto References" }))
          map("n", "gy", "<cmd>Glance type_definitions<cr>", vim.tbl_extend("force", opts, { desc = "Goto Type Definitions" }))
          if client and client.name == "intellij" and vim.bo[event.buf].filetype == "java" then
            map(
              "n",
              "gt",
              "<cmd>IntellijLspTypeHierarchy subtypes<cr>",
              vim.tbl_extend("force", opts, { desc = "Type Hierarchy (subtypes)" })
            )
          end
          map("n", "gI", "<cmd>Glance implementations<cr>", vim.tbl_extend("force", opts, { desc = "Goto Implementations" }))

          -- Native LSP
          map("n", "gD", vim.lsp.buf.declaration, vim.tbl_extend("force", opts, { desc = "Goto declaration" }))
          map("n", "K", vim.lsp.buf.hover, vim.tbl_extend("force", opts, { desc = "Hover" }))
          map("n", "gK", vim.lsp.buf.signature_help, vim.tbl_extend("force", opts, { desc = "Signature help" }))
          -- <leader>ca is handled globally by actions-preview.nvim
          map("n", "<leader>cr", lsp_rename.rename, vim.tbl_extend("force", opts, { desc = "Rename" }))

          -- Enable inlay hints if supported
          if client and client.server_capabilities.inlayHintProvider then
            vim.defer_fn(function()
              inlay_hints.apply_for_buffer(event.buf)
            end, 100)
          end
        end,
      })

      -- LSP server management
      map("n", "<leader>lr", "<cmd>LspRestart<cr>", { desc = "Restart LSP" })
      map("n", "<leader>li", show_lsp_info, { desc = "LSP info" })
      map("n", "<leader>ll", open_lsp_log, { desc = "LSP log" })

      local capabilities =
        vim.tbl_deep_extend("force", require("blink.cmp").get_lsp_capabilities(), require("lsp-file-operations").default_capabilities())
      vim.lsp.config("*", {
        capabilities = capabilities,
      })
      require("util.clangd_bootstrap").setup()
      require("util.cpp_toolchain").setup()

      local pyright_cmd = resolve_pyright_cmd()
      vim.lsp.config("pyright", {
        cmd = pyright_cmd,
      })
      vim.lsp.enable("pyright")
      vim.lsp.config("pylsp", require("util.python_refactoring"))
      vim.lsp.enable("pylsp")

      vim.lsp.config("ruby_lsp", {
        cmd = function(dispatchers, config)
          return vim.lsp.rpc.start(ruby.ruby_lsp_cmd(config and config.root_dir), dispatchers, {
            cwd = config and config.root_dir or nil,
          })
        end,
        filetypes = { "ruby", "eruby" },
        root_dir = ruby.root_dir,
        init_options = {
          formatter = "auto",
        },
        settings = {
          rubyLsp = {
            rubyVersionManager = {
              identifier = "rvm",
            },
          },
        },
      })
      vim.lsp.enable("ruby_lsp")

      vim.lsp.config("gopls", {
        cmd = { "gopls" },
        filetypes = { "go", "gomod", "gowork", "gotmpl" },
        -- Keep nvim-lspconfig's callback-based Go workspace/module root policy.
        settings = {
          gopls = {
            completeUnimported = true,
            usePlaceholders = true,
            analyses = {
              unusedparams = true,
              shadow = true,
            },
            staticcheck = true,
            gofumpt = true,
            hints = {
              assignVariableTypes = true,
              compositeLiteralFields = true,
              compositeLiteralTypes = true,
              constantValues = true,
              functionTypeParameters = true,
              parameterNames = true,
              rangeVariableTypes = true,
            },
            annotations = {
              bounds = true,
              escape = true,
              inline = true,
            },
          },
        },
      })

      vim.lsp.config("lua_ls", {
        on_init = function(client)
          if client.workspace_folders then
            local path = client.workspace_folders[1].name
            if path ~= vim.fn.stdpath("config") and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc")) then
              return
            end
          end

          client.config.settings.Lua = vim.tbl_deep_extend("force", client.config.settings.Lua or {}, {
            runtime = {
              version = "LuaJIT",
            },
            workspace = {
              checkThirdParty = false,
              library = { vim.env.VIMRUNTIME },
            },
            telemetry = {
              enable = false,
            },
            hint = {
              enable = true,
              arrayIndex = "Auto",
              await = true,
              awaitPropagate = true,
              paramName = "Literal",
              paramType = true,
              setType = true,
              semicolon = "Disable",
            },
          })
        end,
        settings = {
          Lua = {},
        },
      })

      vim.lsp.config("jsonls", {
        before_init = function(_, new_config)
          local ok_schemastore, schemastore = pcall(require, "schemastore")
          if not ok_schemastore then
            return
          end
          new_config.settings = new_config.settings or {}
          new_config.settings.json = new_config.settings.json or {}
          new_config.settings.json.schemas = new_config.settings.json.schemas or {}
          vim.list_extend(new_config.settings.json.schemas, schemastore.json.schemas())
        end,
        settings = {
          json = {
            validate = { enable = true },
          },
        },
      })

      vim.lsp.config("yamlls", {
        before_init = function(_, new_config)
          local ok_schemastore, schemastore = pcall(require, "schemastore")
          if not ok_schemastore then
            return
          end
          new_config.settings = new_config.settings or {}
          new_config.settings.yaml = new_config.settings.yaml or {}
          new_config.settings.yaml.schemas = vim.tbl_extend("force", new_config.settings.yaml.schemas or {}, schemastore.yaml.schemas())
        end,
        settings = {
          yaml = {
            schemaStore = {
              enable = false,
              url = "",
            },
          },
        },
      })

      local servers = {
        "astro",
        "lua_ls",
        "bashls",
        "helm_ls",
        "jsonls",
        "yamlls",
        "gopls",
        "pyright",
        "pylsp",
        "ts_ls",
      }
      if not require("util.clangd_bootstrap").supported() then
        servers[#servers + 1] = "clangd"
      end
      require("mason-lspconfig").setup({
        ensure_installed = servers,
        automatic_enable = {
          exclude = { "pyright", "pylsp", "jdtls", "clangd" },
        },
      })

      -- Java keymaps (using <leader>j group defined in which-key)
      local java_debug = require("util.java_debug")
      local java_runner = require("util.java_runner")
      map("n", "<leader>jr", java_runner.run_main, { desc = "Run Main" })
      map("n", "<leader>jd", java_debug.debug_main, { desc = "Debug Main" })
      map("n", "<leader>jc", java_runner.stop_main, { desc = "Stop Main" })
      map("n", "<leader>jl", java_runner.toggle_logs, { desc = "Toggle Runner Logs" })
      map("n", "<leader>ja", java_debug.attach_remote, { desc = "Attach Remote JVM" })
    end,
  },

  -- Code action preview with diff (replaces default code action picker)
  {
    "aznhe21/actions-preview.nvim",
    keys = {
      { "<leader>ca", mode = { "n", "v" }, desc = "Code action" },
      { "<A-CR>", mode = { "n", "v", "i" }, desc = "Code action" },
    },
    config = function()
      local function native_code_action()
        vim.lsp.buf.code_action()
      end

      local function set_code_action_maps(code_action)
        local function code_actions_from_any_mode()
          if vim.fn.mode() == "i" then
            vim.cmd("stopinsert")
            vim.schedule(code_action)
            return
          end

          code_action()
        end

        vim.keymap.set({ "n", "v" }, "<leader>ca", code_action, { desc = "Code action" })
        vim.keymap.set({ "n", "v", "i" }, "<A-CR>", code_actions_from_any_mode, { desc = "Code action" })
      end

      local actions_ok, actions = pcall(require, "actions-preview")
      local hl_ok, hl = pcall(require, "actions-preview.highlight")
      local themes_ok, themes = pcall(require, "telescope.themes")
      local entry_display_ok, entry_display = pcall(require, "telescope.pickers.entry_display")

      if not (actions_ok and hl_ok and themes_ok and entry_display_ok) then
        vim.notify("actions-preview unavailable; using native LSP code actions", vim.log.levels.WARN)
        set_code_action_maps(native_code_action)
        return
      end

      local function classify_action(action)
        local raw = action.action or {}
        local has_edit = raw.edit ~= nil
        local has_command = raw.command ~= nil
        local label

        if has_edit and has_command then
          label = "edit+cmd"
        elseif has_edit then
          label = "diff"
        elseif has_command then
          label = "cmd"
        else
          label = "plain"
        end

        return {
          client = action:client_name(),
          has_edit = has_edit,
          has_command = has_command,
          label = label,
        }
      end

      local function make_value(action)
        local meta = classify_action(action)
        local title = string.format("[%s] %s", meta.label, action:title())

        return {
          title = title,
          client_name = meta.client,
          meta = meta,
          -- Keep previewable actions grouped before command-only ones.
          ordinal = string.format("%d %d %s %s", meta.has_edit and 0 or 1, meta.has_command and 1 or 0, meta.client, action:title()),
        }
      end

      local function make_make_display()
        local displayer = entry_display.create({
          separator = " ",
          items = {
            { width = 8 },
            { width = 12 },
            { remaining = true },
          },
        })

        return function(entry)
          local value = entry.value
          local meta = value.meta or {}
          local kind_hl = meta.has_edit and "DiagnosticOk" or (meta.has_command and "DiagnosticWarn" or "Comment")

          return displayer({
            { string.format("[%s]", meta.label or "plain"), kind_hl },
            { value.client_name or "", "Comment" },
            { value.title or "", "Normal" },
          })
        end
      end

      local setup_ok, setup_err = pcall(actions.setup, {
        diff = {
          algorithm = "patience",
          ignore_whitespace = true,
          ctxlen = 4,
        },
        highlight_command = {
          function()
            return hl.delta()
          end,
        },
        telescope = vim.tbl_extend(
          "force",
          themes.get_dropdown({
            layout_config = {
              width = 0.85,
            },
          }),
          {
            sorting_strategy = "ascending",
            layout_strategy = "vertical",
            layout_config = {
              width = 0.85,
              height = 0.9,
              prompt_position = "top",
              preview_cutoff = 20,
              preview_height = function(_, _, max_lines)
                return math.max(15, max_lines - 12)
              end,
            },
            make_value = make_value,
            make_make_display = make_make_display,
          }
        ),
      })

      if not setup_ok then
        vim.notify("actions-preview setup failed; using native LSP code actions: " .. tostring(setup_err), vim.log.levels.WARN)
        set_code_action_maps(native_code_action)
        return
      end

      local function preview_or_native_code_action()
        local ok, err = pcall(actions.code_actions)
        if ok then
          return
        end

        vim.notify("actions-preview failed; using native LSP code actions: " .. tostring(err), vim.log.levels.WARN)
        native_code_action()
      end

      set_code_action_maps(preview_or_native_code_action)
    end,
  },

  -- Inline diagnostics with wrapping support (replaces built-in virtual_text/virtual_lines)
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "LspAttach",
    priority = 1000,
    opts = {
      preset = "modern",
      options = {
        show_source = true,
        use_icons_from_diagnostic = true,
        multilines = {
          enabled = true,
          always_show = false,
        },
        overflow = {
          mode = "wrap",
        },
        break_line = {
          enabled = true,
          after = 80,
        },
      },
    },
    config = function(_, opts)
      local tid = require("tiny-inline-diagnostic")
      tid.setup(opts)
      require("util.preferences").bind_inline_diagnostics(tid)
      require("util.preferences").apply("inline_diagnostics")
      vim.diagnostic.config({ virtual_text = false })
    end,
  },

  -- Faster, on-demand Neovim/plugin LuaLS types
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
      },
    },
  },

  -- JSON / YAML schemas for jsonls and yamlls
  {
    "b0o/SchemaStore.nvim",
    lazy = true,
  },
}
