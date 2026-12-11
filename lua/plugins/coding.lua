-- ./lua/plugins/coding.lua

local function delete_yank_entry(prompt_bufnr)
  require("util.yank_history").delete_selection(prompt_bufnr)
end

-- Coding: Mini.nvim utilities for coding
return {
  -- Context-aware comment strings (e.g. JSX, Vue, HTML embedded langs)
  {
    "JoosepAlviste/nvim-ts-context-commentstring",
    lazy = true,
    opts = { enable_autocmd = false },
  },

  -- Comments
  {
    "numToStr/Comment.nvim",
    dependencies = { "JoosepAlviste/nvim-ts-context-commentstring" },
    keys = {
      { "gc", mode = { "n", "x" }, desc = "Comment toggle linewise" },
      { "gb", mode = { "n", "x" }, desc = "Comment toggle blockwise" },
      { "псс", "gcc", mode = "n", remap = true, desc = "which_key_ignore" },
    },
    config = function()
      require("Comment").setup({
        pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook(),
      })
      -- Match the full Russian sequence before the per-key aliases can split it.
      vim.keymap.set("n", "псс", "gcc", { remap = true, desc = "which_key_ignore" })
    end,
  },

  -- Surround
  {
    "echasnovski/mini.surround",
    keys = {
      { "gsa", mode = { "n", "x" }, desc = "Add surrounding" },
      { "gsd", desc = "Delete surrounding" },
      { "gsf", desc = "Find right surrounding" },
      { "gsF", desc = "Find left surrounding" },
      { "gsh", desc = "Highlight surrounding" },
      { "gsr", desc = "Replace surrounding" },
      { "gsn", desc = "Update `MiniSurround.config.n_lines`" },
    },
    opts = {
      mappings = {
        add = "gsa",
        delete = "gsd",
        find = "gsf",
        find_left = "gsF",
        highlight = "gsh",
        replace = "gsr",
        update_n_lines = "gsn",
      },
    },
  },

  -- Better text objects
  {
    "echasnovski/mini.ai",
    event = "VeryLazy",
    opts = function()
      local ai = require("mini.ai")
      return {
        n_lines = 500,
        custom_textobjects = {
          -- Let the raw Russian word key fall back to the native word objects.
          ["ц"] = false,
          o = ai.gen_spec.treesitter({
            a = { "@block.outer", "@conditional.outer", "@loop.outer" },
            i = { "@block.inner", "@conditional.inner", "@loop.inner" },
          }, {}),
          -- Direct af/if/ac/ic belong to Treesitter textobjects (keymaps.lua).
          -- These specs also power mini.ai's next/last variants: anf/alf/etc.
          f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }, {}),
          c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }, {}),
          t = { "<([%p%w]-)%f[^<%w][^<>]->.-</%1>", "^<.->().*()</[^/]->$" },
        },
      }
    end,
    config = function(_, opts)
      require("mini.ai").setup(opts)
      vim.keymap.set({ "o", "x" }, "iц", "iw", { desc = "which_key_ignore" })
      vim.keymap.set({ "o", "x" }, "aц", "aw", { desc = "which_key_ignore" })
    end,
  },

  -- Yank history
  {
    "gbprod/yanky.nvim",
    event = "VeryLazy",
    opts = {
      ring = { history_length = 50 },
      picker = {
        telescope = {
          mappings = {
            i = {
              ["<c-x>"] = delete_yank_entry,
              ["<c-ч>"] = delete_yank_entry,
            },
            n = {
              d = delete_yank_entry,
              ["в"] = delete_yank_entry,
              y = function(prompt_bufnr)
                local register = require("yanky.utils").get_default_register()
                require("yanky.telescope.mapping").set_register(register)(prompt_bufnr)
              end,
            },
          },
        },
      },
    },
    keys = {
      { "p", "<Plug>(YankyPutAfter)", mode = "n", desc = "Put after" },
      { "P", "<Plug>(YankyPutBefore)", mode = "n", desc = "Put before" },
      { "p", '"_dP', mode = "x", desc = "Put (preserve yank)" },
      { "P", '"_dP', mode = "x", desc = "Put before (preserve yank)" },
      { "<C-p>", "<Plug>(YankyPreviousEntry)", desc = "Cycle yank backward" },
      { "<C-n>", "<Plug>(YankyNextEntry)", desc = "Cycle yank forward" },
      {
        "<C-CR>",
        function()
          require("util.yank_history").open_history()
        end,
        mode = { "n", "x" },
        desc = "Yank history",
      },
      {
        "<C-A-CR>",
        function()
          require("util.yank_history").open_ring_history()
        end,
        mode = { "n", "x" },
        desc = "Yank ring history",
      },
    },
  },

  -- Auto pairs
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {
      check_ts = true,
      ts_config = {
        lua = { "string", "source" },
        java = { "string" },
      },
    },
  },

  -- Auto-close and auto-rename HTML/JSX/TSX/Astro/XML tags
  {
    "windwp/nvim-ts-autotag",
    event = "InsertEnter",
    opts = {},
  },

  -- One-key Treesitter split/join for blocks, argument lists, arrays, and structs
  {
    "Wansmer/treesj",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    keys = {
      {
        "<leader>cj",
        function()
          require("treesj").toggle()
        end,
        desc = "Toggle split/join",
      },
      {
        "<leader>cJ",
        function()
          require("treesj").toggle({ split = { recursive = true } })
        end,
        desc = "Toggle split/join (recursive)",
      },
    },
    opts = {
      use_default_keymaps = false,
      max_join_length = 240,
    },
  },
}
