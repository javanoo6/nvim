-- ./lua/plugins/editor.lua

-- Editor: Navigation, file explorer, git integration

-- Expand a Neo-tree directory through single-child directory chains and stop at
-- the first directory that actually branches or contains files.
local function expand_neotree_directory(state, node)
  local fs = require("neo-tree.sources.filesystem")
  local renderer = require("neo-tree.ui.renderer")

  state.explicitly_opened_nodes = state.explicitly_opened_nodes or {}

  local function children_of(n)
    return state.tree:get_nodes(n:get_id()) or {}
  end

  local function step(n)
    if n.type ~= "directory" then
      return
    end

    local continue_from = function()
      local children = children_of(n)
      if #children == 1 and children[1].type == "directory" then
        step(children[1])
        return
      end

      renderer.redraw(state)
      renderer.focus_node(state, n:get_id())
    end

    if n.loaded == false then
      fs.toggle_directory(state, n, nil, true, false, continue_from)
      return
    end

    if not n:is_expanded() then
      n:expand()
      state.explicitly_opened_nodes[n:get_id()] = true
    end

    continue_from()
  end

  step(node)
end

return {
  -- LSP-aware file operations (rename file → update imports)
  {
    "antosha417/nvim-lsp-file-operations",
    lazy = true,
    dependencies = {
      "nvim-lua/plenary.nvim",
    },
  },

  -- Telescope
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    version = false,
    dependencies = {
      "nvim-lua/plenary.nvim",
      {
        "nvim-telescope/telescope-fzf-native.nvim",
        build = "make",
        enabled = vim.fn.executable("make") == 1,
        config = function()
          require("telescope").load_extension("fzf")
        end,
      },
    },
    keys = {
      {
        "<leader><space>",
        function()
          require("telescope.builtin").find_files({ cwd = require("util").get_explorer_cwd() })
        end,
        desc = "Find files (cwd)",
      },
      {
        "<leader>ff",
        function()
          require("telescope.builtin").find_files({ cwd = require("util").get_explorer_cwd() })
        end,
        desc = "Find files (cwd)",
      },
      {
        "<leader>fF",
        function()
          require("util").pick("files")
        end,
        desc = "Find files (root)",
      },
      {
        "<leader>fg",
        function()
          require("telescope.builtin").live_grep({
            cwd = require("util").get_explorer_cwd(),
            additional_args = { "--fixed-strings" },
            prompt_title = "Grep literal (cwd)",
          })
        end,
        desc = "Grep literal (cwd)",
      },
      {
        "<leader>fG",
        function()
          require("util").pick("live_grep", {
            additional_args = { "--fixed-strings" },
            prompt_title = "Grep literal (root)",
          })
        end,
        desc = "Grep literal (root)",
      },
      {
        "<leader>fi",
        function()
          require("telescope.builtin").live_grep({
            cwd = require("util").get_explorer_cwd(),
            additional_args = { "--fixed-strings", "--no-ignore" },
            prompt_title = "Grep literal ignored (cwd)",
            defer_grep_preview = true,
          })
        end,
        desc = "Grep literal ignored files (cwd)",
      },
      {
        "<leader>fI",
        function()
          require("util").pick("live_grep", {
            additional_args = { "--fixed-strings", "--no-ignore" },
            prompt_title = "Grep literal ignored (root)",
            defer_grep_preview = true,
          })
        end,
        desc = "Grep literal ignored files (root)",
      },
      {
        "<leader>f/",
        function()
          require("telescope.builtin").live_grep({
            cwd = require("util").get_explorer_cwd(),
            prompt_title = "Grep regex (cwd)",
          })
        end,
        desc = "Grep regex (cwd)",
      },
      {
        "<leader>f?",
        function()
          require("util").pick("live_grep", { prompt_title = "Grep regex (root)" })
        end,
        desc = "Grep regex (root)",
      },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Buffers" },
      { "<leader>fR", "<cmd>Telescope oldfiles<cr>", desc = "Recent files" },
      {
        "<leader>Hy",
        function()
          require("util.yank_history").open_history()
        end,
        desc = "Yank history",
      },
      { "<leader>Hc", "<cmd>Telescope command_history<cr>", desc = "Command history" },
      { "<leader>Hs", "<cmd>Telescope search_history<cr>", desc = "Search history" },
      { "<leader>fr", "<cmd>Telescope resume<cr>", desc = "Resume last search" },
      {
        "<leader>fe",
        function()
          vim.ui.input({ prompt = "Extension: " }, function(ext)
            if ext and ext ~= "" then
              require("telescope.builtin").live_grep({
                glob_pattern = "*." .. ext,
                additional_args = { "--fixed-strings" },
                prompt_title = "Grep literal in *." .. ext,
              })
            end
          end)
        end,
        desc = "Grep literal by extension",
      },
      {
        "<leader>fE",
        function()
          vim.ui.input({ prompt = "Extension: " }, function(ext)
            if ext and ext ~= "" then
              require("telescope.builtin").live_grep({
                glob_pattern = "*." .. ext,
                prompt_title = "Grep regex in *." .. ext,
              })
            end
          end)
        end,
        desc = "Grep regex by extension",
      },
      { "<leader>:", "<cmd>Telescope command_history<cr>", desc = "Command history" },
      { "<leader>ss", "<cmd>Telescope lsp_document_symbols<cr>", desc = "Document symbols" },
      { "<leader>sS", "<cmd>Telescope lsp_workspace_symbols<cr>", desc = "Workspace symbols" },
    },
    opts = function()
      local actions = require("telescope.actions")
      local search_picker = { temp__scrolling_limit = 5000 }
      local previewable_extensions = {
        java = true,
        go = true,
        py = true,
        lua = true,
        ts = true,
        js = true,
        tsx = true,
        jsx = true,
        rs = true,
        c = true,
        cpp = true,
        h = true,
        hpp = true,
        sh = true,
        bash = true,
        zsh = true,
        yaml = true,
        yml = true,
        json = true,
        toml = true,
        md = true,
        sql = true,
        html = true,
        css = true,
        xml = true,
        kt = true,
        swift = true,
        rb = true,
        php = true,
        cs = true,
      }
      return {
        pickers = {
          find_files = search_picker,
          live_grep = search_picker,
          buffers = search_picker,
          oldfiles = search_picker,
          resume = search_picker,
        },
        defaults = {
          scroll_strategy = "limit",
          prompt_prefix = " ",
          selection_caret = "  ",
          -- Ignore binary and generated files
          file_ignore_patterns = {
            "%.git/",
            "%.DS_Store$",
            "intellij%-code%-formatter/",
            "node_modules/",
            "%.jpg$",
            "%.jpeg$",
            "%.png$",
            "%.gif$",
            "%.webp$",
            "%.ico$",
            "%.svg$",
            "%.mp4$",
            "%.webm$",
            "%.avi$",
            "%.mov$",
            "%.pdf$",
            "%.zip$",
            "%.tar$",
            "%.gz$",
            "%.exe$",
            "%.dll$",
            "%.so$",
            "%.dylib$",
            "%.bin$",
            "%.class$",
            "%.jar$",
            "%.war$",
            "%.ear$",
            "%.o$",
            "%.obj$",
            "%.a$",
            "%.lib$",
            "%.pyc$",
            "__pycache__/",
            "%.min.js$",
            "%.min.css$",
            "dist/",
            "build/",
            "target/",
            "%.lock$",
          },
          grep_previewer = function(opts)
            local previewer = require("telescope.previewers").vim_buffer_vimgrep.new(opts)
            if not (opts and opts.defer_grep_preview) then
              return previewer
            end

            local preview = previewer.preview
            local request_id = 0
            function previewer:preview(entry, status)
              request_id = request_id + 1
              if not entry then
                return preview(self, entry, status)
              end

              local request = request_id
              local winid = status.layout.preview.winid
              -- The stock previewer loads and caches a buffer for every file it visits.
              vim.defer_fn(function()
                if request == request_id and vim.api.nvim_win_is_valid(winid) then
                  preview(self, entry, status)
                end
              end, 80)
            end
            return previewer
          end,
          preview = {
            filetype_hook = function(filepath)
              local ext = filepath:match("%.([^%.]+)$")
              if ext and previewable_extensions[ext] then
                return true
              end
              return false
            end,
          },
          mappings = {
            i = {
              ["<C-j>"] = actions.move_selection_next,
              ["<C-k>"] = actions.move_selection_previous,
              ["<C-n>"] = actions.cycle_history_next,
              ["<C-p>"] = actions.cycle_history_prev,
              ["<esc>"] = actions.close,
              ["<C-d>"] = actions.preview_scrolling_down,
              ["<C-u>"] = actions.preview_scrolling_up,
              ["<Home>"] = actions.move_to_top,
              ["<End>"] = actions.move_to_bottom,
              ["<C-q>"] = actions.smart_send_to_qflist + actions.open_qflist,
            },
          },
        },
      }
    end,
    config = function(_, opts)
      local default_status_text = require("telescope.config").values.get_status_text
      opts.defaults.get_status_text = function(picker, status)
        if (status and not status.completed) or not picker:get_selection() then
          return default_status_text(picker, status)
        end

        local position = picker:get_index(picker:get_selection_row())
        local total = picker.manager:num_results()
        local text = string.format("%d / %d", position, total)
        local selected = #picker:get_multi_selection()
        if selected > 0 then
          text = string.format("%d selected | %s", selected, text)
        end

        local cursor = vim.api.nvim_win_get_cursor(picker.prompt_win)
        local line = vim.api.nvim_buf_get_lines(picker.prompt_bufnr, cursor[1] - 1, cursor[1], false)[1]
        local cursor_width = vim.fn.strdisplaywidth(line:sub(1, cursor[2]))
        if cursor_width + #text >= vim.api.nvim_win_get_width(picker.prompt_win) then
          return ""
        end
        return text
      end
      require("telescope").setup(opts)
      vim.api.nvim_create_autocmd("User", {
        group = vim.api.nvim_create_augroup("TelescopeResultPosition", { clear = true }),
        pattern = { "TelescopeKeymap", "TelescopeResumePost" },
        callback = function()
          local prompt = vim.api.nvim_get_current_buf()
          local picker = require("telescope.actions.state").get_current_picker(prompt)
          if picker and picker:get_selection() then
            picker:get_status_updater(picker.prompt_win, prompt)()
          end
        end,
      })
      require("util").picker = require("telescope.builtin")
      if package.loaded.project_nvim then
        pcall(require("telescope").load_extension, "projects")
      end
    end,
  },

  -- File explorer
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
      "folke/snacks.nvim",
      -- Window picker for choosing which window to open files in
      {
        "s1n7ax/nvim-window-picker",
        version = "2.*",
        config = function()
          require("window-picker").setup({
            filter_rules = {
              include_current_win = false,
              autoselect_one = true,
              -- Filter out floating windows and neo-tree
              bo = {
                filetype = { "neo-tree", "neo-tree-popup", "notify" },
                buftype = { "terminal", "quickfix" },
              },
            },
          })
        end,
      },
    },
    keys = {
      {
        "<leader>e",
        function()
          local util = require("util")
          local dir = util.get_explorer_cwd()
          util.pin_explorer_cwd(dir)
          require("neo-tree.command").execute({
            toggle = true,
            dir = dir,
            reveal = util.neotree_reveal_on_open_enabled(),
          })
        end,
        desc = "Explorer (cwd)",
      },
      {
        "<leader>E",
        function()
          local util = require("util")
          local dir = util.get_root()
          util.pin_explorer_cwd(dir)
          require("neo-tree.command").execute({
            toggle = true,
            dir = dir,
            reveal = util.neotree_reveal_on_open_enabled(),
          })
        end,
        desc = "Explorer (root)",
      },
    },
    opts = {
      event_handlers = {
        {
          event = "neo_tree_window_before_open",
          handler = function(args)
            require("util.session_scrub").wipe_orphaned_neotree_buffers(args and args.source)
          end,
        },
        {
          event = "neo_tree_window_before_close",
          handler = function(args)
            if args.source == "filesystem" then
              require("neo-tree.sources.common.preview").hide()
            end
          end,
        },
        {
          event = "after_render",
          handler = function(state)
            if state.name ~= "filesystem" or not state.winid or not vim.api.nvim_win_is_valid(state.winid) then
              return
            end
            if vim.api.nvim_get_current_win() ~= state.winid or vim.w[state.winid].neotree_preview_started then
              return
            end
            -- Start once per window, after the initial selection is available.
            -- Reuse P's config and let later renders preserve a manual toggle-off.
            vim.w[state.winid].neotree_preview_started = true
            if not require("neo-tree.sources.common.preview").is_active() then
              state.resolved_mappings["P"].handler()
            end
          end,
        },
        {
          event = "file_opened",
          handler = function()
            require("neo-tree.command").execute({ action = "close" })
          end,
        },
        {
          event = "file_added",
          handler = function(path)
            require("util.java_file_templates").on_file_added(path)
          end,
        },
      },
      filesystem = {
        bind_to_cwd = false,
        cwd_target = {
          -- Keep the sidebar aligned with explicit :cd and with the custom
          -- scope switch below. The default "tab" target can preserve an old
          -- tab-local cwd and make <leader>e reopen the previous directory.
          sidebar = "global",
          current = "window",
        },
        -- Keep background buffer switches from moving the tree. Reveal-on-open
        -- is handled explicitly by the local open mappings instead.
        follow_current_file = { enabled = false },
        hijack_netrw_behavior = "open_current",
        commands = {
          -- IntelliJ-style package toggle:
          -- collapse an already expanded non-root directory, otherwise expand
          -- through single-child directory chains and stop at the first
          -- directory that actually branches or contains files.
          smart_open = function(state)
            local node = state.tree:get_node()
            if not node then
              return
            end

            local renderer = require("neo-tree.ui.renderer")
            local open_file = require("neo-tree.utils").open_file

            if node.type ~= "directory" then
              open_file(state, node:get_id())
              return
            end

            state.explicitly_opened_nodes = state.explicitly_opened_nodes or {}

            local root = state.tree:get_nodes()[1]
            local is_root = root and node:get_id() == root:get_id()
            if node:is_expanded() then
              if not is_root then
                node:collapse()
                state.explicitly_opened_nodes[node:get_id()] = false
                renderer.redraw(state)
                renderer.focus_node(state, node:get_id())
              end
              return
            end

            expand_neotree_directory(state, node)
          end,
          -- Expand a collapsed directory (following single-child chains like smart_open),
          -- or move to its first child when already expanded. No-op on files.
          navigate_right = function(state)
            local node = state.tree:get_node()
            if not node or node.type ~= "directory" then
              return
            end

            local renderer = require("neo-tree.ui.renderer")
            if node:is_expanded() then
              local children = state.tree:get_nodes(node:get_id()) or {}
              if children[1] then
                renderer.focus_node(state, children[1]:get_id())
              end
              return
            end

            expand_neotree_directory(state, node)
          end,
          -- Collapse an expanded non-root directory, otherwise jump to parent.
          navigate_left = function(state)
            local tree = state.tree
            local node = tree:get_node()
            if not node then
              return
            end

            local renderer = require("neo-tree.ui.renderer")
            local root = tree:get_nodes()[1]
            local is_root = root and node:get_id() == root:get_id()

            if node.type == "directory" and node:has_children() and node:is_expanded() and not is_root then
              node:collapse()
              if state.explicitly_opened_nodes and state.explicitly_opened_nodes[node:get_id()] then
                state.explicitly_opened_nodes[node:get_id()] = false
              end
              renderer.redraw(state)
              renderer.focus_node(state, node:get_id())
              return
            end

            local parent_id = node:get_parent_id()
            if parent_id then
              renderer.focus_node(state, parent_id)
            end
          end,
          -- Open with window picker
          open_with_window_picker = function(state)
            local node = state.tree:get_node()
            local path = node:get_id()
            local open = require("neo-tree.utils").open_file

            -- Use window picker to select window
            local ok, window_picker = pcall(require, "window-picker")
            if not ok then
              -- Fallback to default open if window-picker not available
              open(state, path)
              return
            end

            local picked_window_id = window_picker.pick_window({
              include_current_win = false,
            }) or vim.api.nvim_get_current_win()

            -- Set the picked window as current and open file there
            vim.api.nvim_set_current_win(picked_window_id)
            open(state, path)
          end,
          copy_absolute_path = function(state)
            local node = state.tree:get_node()
            if not node then
              return
            end
            local path = node:get_id()

            local register, err = require("util.clipboard").set_text(path)
            if register == "+" then
              vim.notify("Copied path to clipboard: " .. path)
              return
            end

            vim.notify("Copied path to unnamed register: " .. path .. "\nClipboard unavailable: " .. tostring(err), vim.log.levels.WARN)
          end,
          apply_scope_root = function(path)
            local util = require("util")
            local escaped = vim.fn.fnameescape(path)

            util.pin_explorer_cwd(path)
            vim.api.nvim_set_current_dir(path)
            vim.cmd("tcd " .. escaped)

            for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
              if vim.api.nvim_win_is_valid(win) then
                local cfg = vim.api.nvim_win_get_config(win)
                local buf = vim.api.nvim_win_get_buf(win)
                local ft = vim.bo[buf].filetype
                if cfg.relative == "" and ft ~= "neo-tree" and ft ~= "neo-tree-popup" then
                  vim.api.nvim_win_call(win, function()
                    vim.cmd("lcd " .. escaped)
                  end)
                end
              end
            end
          end,
          close_and_remember_root = function(state)
            local util = require("util")
            if state.path then
              util.pin_explorer_cwd(state.path)
            end
            require("neo-tree.sources.common.commands").close_window(state)
          end,
          set_scope_root = function(state)
            local node = state.tree:get_node()
            while node and node.type ~= "directory" do
              local parent_id = node:get_parent_id()
              node = parent_id and state.tree:get_node(parent_id) or nil
            end

            if not node then
              return
            end

            local path = node:get_id()
            state.commands.apply_scope_root(path)

            require("neo-tree.sources.filesystem")._navigate_internal(state, path, nil, nil, false)
            require("util").pin_explorer_cwd(path)
          end,
        },
        window = {
          mappings = {
            -- Override default open behavior
            ["<cr>"] = "smart_open",
            ["<Left>"] = "navigate_left",
            ["<Right>"] = "navigate_right",
            ["."] = "set_scope_root",
            ["o"] = "open",
            ["P"] = {
              "toggle_preview",
              config = {
                use_float = true,
                use_image_nvim = false,
                use_snacks_image = true,
              },
            },
            ["l"] = "focus_preview",
            ["s"] = "open_with_window_picker", -- Open with window picker
            ["Y"] = "copy_absolute_path",
            ["<C-y>"] = "copy_absolute_path",
            ["<C-u>"] = { "scroll_preview", config = { direction = 10 } },
            ["<C-d>"] = { "scroll_preview", config = { direction = -10 } },
            ["<C-v>"] = "open_vsplit",
            ["<C-x>"] = "open_split",
            ["<C-t>"] = "open_tabnew",
            ["q"] = "close_and_remember_root",
            ["<esc>"] = "close_and_remember_root",
          },
        },
      },
      open_files_do_not_replace_types = { "terminal", "trouble", "qf" },
      window = {
        mappings = {
          ["gH"] = function()
            require("util.focus_help").toggle("neo-tree")
          end,
        },
      },
    },
    config = function(_, opts)
      require("neo-tree").setup(opts)
      require("util.neotree_preview").setup()
      require("lsp-file-operations").setup()
    end,
  },

  -- Oil: buffer-based file manager (rename/move/copy by editing text)
  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = "Oil",
    keys = {
      { "-", "<cmd>Oil<cr>", desc = "Open Oil (parent dir)" },
      {
        "<leader>o",
        function()
          require("oil").open(require("util").get_cwd())
        end,
        desc = "Open Oil (cwd)",
      },
    },
    config = function(_, opts)
      opts.view_options = vim.tbl_extend("force", opts.view_options or {}, {
        show_hidden = require("util.preferences").get("oil_hidden"),
      })
      require("oil").setup(opts)
    end,
    opts = {
      default_file_explorer = false, -- neo-tree stays as netrw replacement
      columns = { "icon" },
      use_default_keymaps = false,
      keymaps = {
        ["g?"] = "actions.show_help",
        ["gH"] = function()
          require("util.focus_help").toggle("oil")
        end,
        ["<CR>"] = "actions.select",
        ["<C-v>"] = "actions.select_vsplit",
        ["<C-x>"] = "actions.select_split",
        ["<C-t>"] = "actions.select_tab",
        ["-"] = "actions.parent",
        ["_"] = "actions.open_cwd",
        ["g."] = function()
          local oil = require("oil")
          oil.toggle_hidden()
          require("util.preferences").set("oil_hidden", require("oil.config").view_options.show_hidden)
        end,
        ["gx"] = "actions.open_external",
        ["<C-r>"] = "actions.refresh",
        ["q"] = "actions.close",
      },
    },
  },

  -- Better escape
  {
    "max397574/better-escape.nvim",
    event = "InsertEnter",
    opts = {
      default_mappings = false,
      mappings = {
        i = {
          j = {
            k = "<Esc>",
            j = "<Esc>",
          },
        },
      },
    },
  },

  -- Lazygit
  {
    "kdheepak/lazygit.nvim",
    cmd = { "LazyGit", "LazyGitConfig", "LazyGitCurrentFile", "LazyGitFilter", "LazyGitFilterCurrentFile" },
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>Gg", "<cmd>LazyGit<cr>", desc = "LazyGit" },
      { "<A-g>", "<cmd>LazyGit<cr>", desc = "LazyGit" },
    },
    config = function()
      require("util.lazygit_config").setup()
      local focus = require("util.lazygit_focus")
      vim.api.nvim_create_user_command("LazyGit", focus.open, {})

      -- Disable <esc> exiting terminal mode in lazygit
      -- so <esc> works properly in lazygit UI
      vim.api.nvim_create_autocmd("TermOpen", {
        pattern = "*lazygit*",
        callback = function(event)
          focus.select(event.buf)

          local function open_terminal()
            require("util.snacks_terminal").toggle()
          end

          local function quit_lazygit_then_terminal()
            local bufnr = vim.api.nvim_get_current_buf()
            local job_id = vim.b[bufnr].terminal_job_id
            local opened = false
            local cancel_exit

            local function open_once()
              if opened then
                return
              end
              opened = true
              if cancel_exit then
                cancel_exit()
              end
              open_terminal()
            end

            if type(job_id) == "number" then
              cancel_exit = require("util.lazygit_open").on_next_exit(job_id, open_once)
              vim.api.nvim_chan_send(job_id, "q")
              vim.defer_fn(function()
                if not opened and cancel_exit then
                  cancel_exit()
                end
              end, 1000)
            else
              vim.schedule(open_once)
            end
          end

          vim.keymap.set("t", "<esc>", "<esc>", { buffer = true, remap = false })
          -- Use <C-q> to exit terminal mode instead
          vim.keymap.set("t", "<C-q>", "<C-\\><C-n>", { buffer = true, desc = "Exit terminal mode" })
          vim.keymap.set("t", "<A-a>", quit_lazygit_then_terminal, { buffer = true, desc = "Quit LazyGit, toggle terminal" })
          vim.keymap.set("t", "<A-m>", function()
            vim.schedule(function()
              require("util.lazygit_open").open_diffview()
            end)
          end, { buffer = true, desc = "Close LazyGit, open Diffview in this Neovim" })
        end,
      })
    end,
  },

  -- Harpoon
  {
    "ThePrimeagen/harpoon",
    branch = "master",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      {
        "<leader>ha",
        function()
          require("harpoon.mark").add_file()
        end,
        desc = "Add file",
      },
      {
        "<leader>hh",
        function()
          require("harpoon.ui").toggle_quick_menu()
        end,
        desc = "Harpoon menu",
      },
      {
        "<leader>h1",
        function()
          require("harpoon.ui").nav_file(1)
        end,
        desc = "File 1",
      },
      {
        "<leader>h2",
        function()
          require("harpoon.ui").nav_file(2)
        end,
        desc = "File 2",
      },
      {
        "<leader>h3",
        function()
          require("harpoon.ui").nav_file(3)
        end,
        desc = "File 3",
      },
      {
        "<leader>h4",
        function()
          require("harpoon.ui").nav_file(4)
        end,
        desc = "File 4",
      },
    },
    opts = { menu = { width = 120 } },
  },
}
