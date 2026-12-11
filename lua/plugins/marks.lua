-- ./lua/plugins/marks.lua

-- Marks.nvim - better marks with persistence
return {
  "chentoast/marks.nvim",
  event = "VeryLazy",
  opts = {
    default_mappings = true,
    builtin_marks = { ".", "<", ">", "^" },
    cyclic = true,
    force_write_shada = false,
    refresh_interval = 1000,
  },
  config = function(_, opts)
    require("marks").setup(opts)
    -- Forward the complete shortcuts before the single-key mark prompt runs.
    vim.keymap.set("n", "ьъ", "m]", { remap = true, desc = "which_key_ignore" })
    vim.keymap.set("n", "ьх", "m[", { remap = true, desc = "which_key_ignore" })
  end,
}
