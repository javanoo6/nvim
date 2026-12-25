-- ./lua/plugins/ui.lua

-- UI: Visual elements - statusline, bufferline, notifications
return {
  -- Icons
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- Which-key
  {
    "folke/which-key.nvim",
    opts = {
      preset = "modern",
      delay = 0,
      triggers = {
        { "<auto>", mode = "nxso" },
        { "<leader>", mode = { "n", "v" } },
      },
      win = {
        width = { min = 36, max = 0.9 },
        padding = { 1, 2 },
      },
      layout = {
        width = { min = 30, max = 50 },
        spacing = 1,
      },
      icons = {
        group = "",
      },
      replace = {
        desc = {
          { "<Plug>%(?(.*)%)?", "%1" },
          { "^%+", "" },
          { "<[cC]md>", "" },
          { "<[cC][rR]>", "" },
          { "<[sS]ilent>", "" },
          { "^lua%s+", "" },
          { "^call%s+", "" },
          { "^:%s*", "" },
          { "^Leader placeholder$", "leader" },
          function(desc)
            return (desc:gsub("^([A-Z])(%l)", function(a, b)
              return a:lower() .. b
            end))
          end,
        },
      },
      sort = { "local", "order", "group", "alphanum" },
    },
    config = function(_, opts)
      local wk = require("which-key")
      wk.setup(opts)

      local function normalize_which_key_highlights()
        local fallbacks = {
          WhichKey = "Function",
          WhichKeyGroup = "Keyword",
          WhichKeyDesc = "Identifier",
          WhichKeySeparator = "Comment",
          WhichKeyValue = "Comment",
          WhichKeyTitle = "FloatTitle",
        }
        for group, fallback in pairs(fallbacks) do
          local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
          if next(hl) == nil then
            hl = vim.api.nvim_get_hl(0, { name = fallback, link = false })
          end
          if next(hl) ~= nil and (hl.italic or (hl.cterm and hl.cterm.italic)) then
            hl.italic = false
            if hl.cterm then
              hl.cterm.italic = false
            end
            vim.api.nvim_set_hl(0, group, hl)
          end
        end
      end

      normalize_which_key_highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("custom_which_key_hl", { clear = true }),
        callback = function()
          vim.schedule(normalize_which_key_highlights)
        end,
      })

      require("util.input").setup_which_key()
      require("util.which_key_refresh").setup()
      require("util.which_key_sections").setup()

      local triggers = require("which-key.triggers")
      if not triggers._custom_reattach_guard then
        local suspend = triggers.suspend
        triggers.suspend = function(mode)
          suspend(mode)
          vim.defer_fn(function()
            if mode and mode.buf:valid() and require("which-key.util").mapmode() == mode.mode then
              pcall(triggers.attach, mode)
            end
          end, vim.o.timeoutlen + 20)
        end
        triggers._custom_reattach_guard = true
      end

      wk.add({
        { "<leader>-", icon = { icon = " ", color = "blue" } },
        { "<leader>|", icon = { icon = " ", color = "blue" } },
        { "<leader>:", icon = { icon = " ", color = "yellow" } },
        { "<leader>U", icon = { icon = "󰕌 ", color = "purple" } },
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code", mode = { "n", "v" } },
        { "<leader>C", group = "conflict", mode = { "n", "v" }, icon = { icon = " ", color = "red" } },
        { "<leader>d", group = "debug", mode = { "n", "v" }, icon = { icon = " ", color = "green" } },
        { "<leader>e", icon = { icon = " ", color = "green" } },
        { "<leader>E", icon = { icon = " ", color = "green" } },
        { "<leader>f", group = "file/find" },
        { "<leader>g", group = "go", icon = { icon = " ", color = "cyan" } },
        { "<leader>gi", group = "go insert" },
        { "<leader>gs", group = "go struct tags" },
        { "<leader>G", group = "git", mode = { "n", "v" } },
        { "<leader>Gh", group = "hunks", mode = { "n", "v" } },
        { "<leader>h", group = "harpoon/dirs", icon = { icon = "󰛢 ", color = "azure" } },
        { "<leader>H", group = "history", icon = { icon = " ", color = "yellow" } },
        { "<leader>l", group = "lsp", icon = { icon = " ", color = "blue" } },
        { "<leader>L", group = "leetcode", icon = { icon = "󰅨 ", color = "yellow" } },
        { "<leader>m", group = "markdown", icon = { icon = " ", color = "blue" } },
        { "<leader>mm", group = "mermaid" },
        { "<leader>mmw", group = "width" },
        { "<leader>mmh", group = "height" },
        { "<leader>j", group = "java", icon = { icon = " ", color = "orange" } },
        { "<leader>o", group = "oil", icon = { icon = "󰏇 ", color = "yellow" } },
        { "<leader>O", group = "obsidian", icon = { icon = "󱓧 ", color = "purple" } },
        { "<leader>p", group = "python", icon = { icon = " ", color = "yellow" } },
        { "<leader>P", group = "plugins", icon = { icon = "󰒲 ", color = "blue" } },
        { "<leader>q", group = "quit/session" },
        { "<leader>r", group = "replace", mode = { "n", "v" }, icon = { icon = "󰛔 ", color = "orange" } },
        { "<leader>s", group = "search" },
        { "<leader>S", group = "sessions" },
        { "<leader>t", group = "test", icon = { icon = " ", color = "green" } },
        { "<leader>T", group = "tasks", icon = { icon = "󰑮 ", color = "green" } },
        { "<leader>u", group = "ui" },
        { "<leader>v", group = "html preview", icon = { icon = " ", color = "orange" } },
        { "<leader>w", group = "windows" },
        { "<leader>x", group = "diagnostics" },
        { "<leader>X", group = "lists/maintenance", icon = { icon = "󱖫 ", color = "yellow" } },
        { "<leader><tab>", group = "tabs" },
        { "[", group = "prev" },
        { "]", group = "next" },
        { "g", group = "goto/misc" },
        { "gc", group = "line comment", mode = { "n", "v" } },
        { "gcc", desc = "Comment line", mode = "n" },
        { "gb", group = "block comment", mode = { "n", "v" } },
        { "gbc", desc = "Comment block line", mode = "n" },
        { "gs", group = "surround", mode = { "n", "v" } },
        { "z", group = "fold" },
      })

      -- Startup can restore the current buffer before which-key's first
      -- BufEnter attach runs, so seed the active buffer once after setup.
      vim.schedule(function()
        pcall(require("which-key.buf").get)
      end)
    end,
  },

  -- Statusline
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = function()
      local lsp_busy_tokens = {}
      local lsp_status_group = require("util").augroup("lualine_lsp_status")
      vim.api.nvim_create_autocmd("LspProgress", {
        group = lsp_status_group,
        callback = function(ev)
          local client_id = ev.data and ev.data.client_id
          local params = ev.data and ev.data.params
          local value = params and params.value
          local token = params and params.token
          if not (client_id and token and value) then
            return
          end
          if value.kind == "end" then
            if lsp_busy_tokens[client_id] then
              lsp_busy_tokens[client_id][token] = nil
              if next(lsp_busy_tokens[client_id]) == nil then
                lsp_busy_tokens[client_id] = nil
              end
            end
          else
            lsp_busy_tokens[client_id] = lsp_busy_tokens[client_id] or {}
            lsp_busy_tokens[client_id][token] = true
          end
        end,
      })
      vim.api.nvim_create_autocmd("LspDetach", {
        group = lsp_status_group,
        callback = function(ev)
          local client_id = ev.data and ev.data.client_id
          if client_id then
            lsp_busy_tokens[client_id] = nil
          end
        end,
      })

      local function has_configured_lsp(ft)
        if not ft or ft == "" then
          return false
        end
        if ft == "java" then
          return true
        end
        for name in pairs(vim.lsp._enabled_configs or {}) do
          local cfg = vim.lsp.config[name]
          if cfg and type(cfg.filetypes) == "table" and vim.tbl_contains(cfg.filetypes, ft) then
            return true
          end
        end
        return false
      end

      local function lsp_status()
        local bufnr = vim.api.nvim_get_current_buf()
        local ft = vim.bo[bufnr].filetype
        if ft == "java" then
          local client = vim.lsp.get_clients({ bufnr = bufnr, name = "intellij" })[1]
          if not client or client:is_stopped() then
            return "red"
          end
          if not require("intellij-lsp.progress").is_ready(client.id) or not require("intellij-lsp.status").is_idle(client.id) then
            return "yellow"
          end
          return "green"
        end

        local clients = vim.lsp.get_clients({ bufnr = bufnr })
        local has_active = false
        for _, client in ipairs(clients) do
          if not client:is_stopped() then
            has_active = true
            if lsp_busy_tokens[client.id] then
              return "yellow"
            end
          end
        end
        if has_active then
          return "green"
        end
        if vim.bo[bufnr].buftype == "" and has_configured_lsp(ft) then
          return "red"
        end
        return "gray"
      end

      local function overseer_status()
        if not package.loaded["overseer"] then
          return ""
        end
        local ok_tl, task_list = pcall(require, "overseer.task_list")
        local ok_c, constants = pcall(require, "overseer.constants")
        if not (ok_tl and ok_c) then
          return ""
        end
        local icons = {
          [constants.STATUS.FAILURE] = "󰅚 ",
          [constants.STATUS.CANCELED] = " ",
          [constants.STATUS.SUCCESS] = "󰄴 ",
          [constants.STATUS.RUNNING] = "󰑮 ",
        }
        local counts = {}
        for _, task in ipairs(task_list.list_tasks({ include_ephemeral = true })) do
          counts[task.status] = (counts[task.status] or 0) + 1
        end
        local pieces = {}
        for _, status in ipairs(constants.STATUS.values) do
          if icons[status] and counts[status] then
            table.insert(pieces, icons[status] .. counts[status])
          end
        end
        return table.concat(pieces, " ")
      end

      return {
        options = {
          theme = "auto",
          globalstatus = true,
          component_separators = { left = "|", right = "|" },
          section_separators = { left = "", right = "" },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch" },
          lualine_c = {
            {
              "diagnostics",
              symbols = {
                error = "E:",
                warn = "W:",
                info = "I:",
                hint = "H:",
              },
            },
            {
              "filetype",
              icon_only = true,
              separator = "",
              padding = { left = 1, right = 0 },
            },
            { "filename", path = 1, symbols = { modified = "●", readonly = "󰌾", unnamed = "[No Name]" } },
          },
          lualine_x = {
            {
              function()
                return require("noice").api.status.command.get()
              end,
              cond = function()
                return package.loaded["noice"] and require("noice").api.status.command.has()
              end,
              color = { fg = "#ff9e64" },
            },
            {
              function()
                return require("noice").api.status.mode.get()
              end,
              cond = function()
                return package.loaded["noice"] and require("noice").api.status.mode.has()
              end,
              color = { fg = "#ff9e64" },
            },
            {
              function()
                return "  " .. require("dap").status()
              end,
              cond = function()
                return package.loaded["dap"] and require("dap").status() ~= ""
              end,
              color = { fg = "#e06c75" },
            },
            {
              overseer_status,
              cond = function()
                return overseer_status() ~= ""
              end,
              color = { fg = "#7aa2f7" },
            },
            {
              function()
                return "●"
              end,
              color = function()
                local state = lsp_status()
                if state == "green" then
                  return { fg = "#98c379" }
                end
                if state == "yellow" then
                  return { fg = "#e5c07b" }
                end
                if state == "red" then
                  return { fg = "#e06c75" }
                end
                return { fg = "#5c6370" }
              end,
              padding = { left = 1, right = 1 },
            },
            {
              function()
                return require("util.statusline_root").get()
              end,
              icon = " ",
              color = { fg = "#6272a4" },
            },
            {
              function()
                local ok, venv_selector = pcall(require, "venv-selector")
                if not ok then
                  return nil
                end

                local venv = venv_selector.venv()
                if not venv or venv == "" then
                  return "no venv"
                end

                return vim.fs.basename(venv)
              end,
              icon = "󰌠",
              cond = function()
                return vim.bo.filetype == "python"
              end,
              color = { fg = "#e5c07b" },
            },
            {
              "encoding",
              cond = function()
                local enc = vim.bo.fileencoding
                return enc ~= "" and enc ~= "utf-8"
              end,
            },
            {
              "fileformat",
              cond = function()
                local ff = vim.bo.fileformat
                return ff ~= "" and ff ~= "unix"
              end,
            },
            {
              "diff",
              symbols = {
                added = "+",
                modified = "~",
                removed = "-",
              },
            },
          },
          lualine_y = {
            { "selectioncount" },
            { "progress", separator = " ", padding = { left = 1, right = 0 } },
            { "location", padding = { left = 0, right = 1 } },
          },
          lualine_z = {
            function()
              return " " .. os.date("%R")
            end,
          },
        },
        extensions = { "lazy", "neo-tree", "trouble", "quickfix", "nvim-dap-ui", "oil", "overseer" },
      }
    end,
  },

  -- Buffer line
  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    keys = {
      {
        "<leader>bp",
        function()
          require("util.bufferline").toggle_pin()
        end,
        desc = "Toggle pin",
      },
      { "<leader>bP", "<Cmd>BufferLineGroupClose ungrouped<CR>", desc = "Delete non-pinned buffers" },
      { "<leader>bo", "<Cmd>BufferLineCloseOthers<CR>", desc = "Delete other buffers" },
      { "<leader>br", "<Cmd>BufferLineCloseRight<CR>", desc = "Delete buffers to the right" },
      { "<leader>bl", "<Cmd>BufferLineCloseLeft<CR>", desc = "Delete buffers to the left" },
      { "<S-h>", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev buffer" },
      { "<S-l>", "<cmd>BufferLineCycleNext<cr>", desc = "Next buffer" },
      { "[b", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev buffer" },
      { "]b", "<cmd>BufferLineCycleNext<cr>", desc = "Next buffer" },
    },
    opts = {
      highlights = {
        fill = {
          bg = { highlight = "TabLineFill", attribute = "bg" },
        },
        background = {
          fg = { highlight = "TabLine", attribute = "fg" },
          bg = { highlight = "TabLine", attribute = "bg" },
        },
        buffer_visible = {
          fg = { highlight = "TabLine", attribute = "fg" },
          bg = { highlight = "TabLine", attribute = "bg" },
        },
        buffer_selected = {
          italic = true,
          bold = false,
          fg = { highlight = "TabLineSel", attribute = "fg" },
          bg = { highlight = "TabLineSel", attribute = "bg" },
        },
        separator = {
          fg = { highlight = "TabLineFill", attribute = "bg" },
          bg = { highlight = "TabLine", attribute = "bg" },
        },
        separator_selected = {
          fg = { highlight = "TabLineFill", attribute = "bg" },
          bg = { highlight = "TabLineSel", attribute = "bg" },
        },
        separator_visible = {
          fg = { highlight = "TabLineFill", attribute = "bg" },
          bg = { highlight = "TabLine", attribute = "bg" },
        },
      },
      options = {
        diagnostics = "nvim_lsp",
        always_show_bufferline = true,
        show_buffer_close_icons = false,
        show_close_icon = false,
        separator_style = "slant",
        indicator = { style = "none" },
        color_icons = true,
        offsets = {
          {
            filetype = "neo-tree",
            text = "Neo-tree",
            highlight = "Directory",
            text_align = "left",
          },
        },
      },
    },
    config = function(_, opts)
      require("bufferline").setup(opts)
      require("util.bufferline").setup()
    end,
  },

  -- Snacks: indent guides, notifications, floating terminal, vim.ui.input / vim.ui.select
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    keys = {
      {
        "<leader>uN",
        function()
          require("snacks").notifier.hide()
        end,
        desc = "Dismiss all notifications",
      },
      {
        "<A-a>",
        function()
          require("util.snacks_terminal").toggle()
        end,
        desc = "Toggle terminal",
        mode = { "n", "t" },
      },
    },
    opts = {
      bigfile = { enabled = true },
      indent = {
        enabled = true,
        indent = {
          char = "│",
        },
        animate = { enabled = false },
        scope = { enabled = false },
        filter = function(buf)
          local excluded = { help = true, lazy = true, mason = true, notify = true, snacks_notif = true }
          return vim.g.snacks_indent ~= false
            and vim.b[buf].snacks_indent ~= false
            and vim.bo[buf].buftype == ""
            and not excluded[vim.bo[buf].filetype]
        end,
      },
      notifier = {
        enabled = true,
        timeout = 3000,
      },
      terminal = {
        shell = "zsh",
        win = {
          position = "float",
          border = "rounded",
          wo = {
            number = false,
            relativenumber = false,
          },
          keys = {
            term_normal = false,
            hide_alt_c = { "<A-c>", "hide", mode = "t", desc = "Hide terminal" },
          },
        },
      },
      input = { enabled = true },
      picker = {
        enabled = true,
        ui_select = true,
        win = {
          input = {
            keys = {
              ["<c-о>"] = { "list_down", mode = { "i", "n" } },
              ["<c-л>"] = { "list_up", mode = { "i", "n" } },
            },
          },
          list = {
            keys = {
              ["<c-о>"] = "list_down",
              ["<c-л>"] = "list_up",
            },
          },
        },
      },
    },
  },

  -- Highlight word under cursor and all its occurrences
  {
    "RRethy/vim-illuminate",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      delay = 100,
      providers = { "lsp", "treesitter", "regex" },
      large_file_cutoff = 2000,
      large_file_overrides = {
        providers = { "lsp" },
      },
    },
    config = function(_, opts)
      require("illuminate").configure(opts)
    end,
  },

  -- Inline hex / CSS / Tailwind color previews
  {
    "brenoprata10/nvim-highlight-colors",
    ft = {
      "css",
      "scss",
      "sass",
      "less",
      "html",
      "javascript",
      "javascriptreact",
      "typescript",
      "typescriptreact",
      "astro",
      "vue",
      "svelte",
      "lua",
    },
    opts = {
      render = "background",
      enable_tailwind = true,
    },
  },
}
