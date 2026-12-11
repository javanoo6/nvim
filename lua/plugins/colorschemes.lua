-- ./lua/plugins/colorschemes.lua

-- Multiple color schemes with easy switching
local function saved_themery_colorscheme()
  local state_path = vim.fn.stdpath("data") .. "/themery/state.json"
  local ok, lines = pcall(vim.fn.readfile, state_path)
  if not ok or #lines == 0 then
    return nil
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if decoded_ok and type(data) == "table" and type(data.colorscheme) == "string" and data.colorscheme ~= "" then
    return data.colorscheme
  end
  return nil
end

local active_colorscheme = saved_themery_colorscheme() or "tokyonight"

local function is_active(prefix)
  return active_colorscheme == prefix or vim.startswith(active_colorscheme, prefix .. "-")
end

local function make_colorscheme_spec(spec, prefix)
  if is_active(prefix) then
    spec.lazy = false
    spec.priority = 1000
    local orig_config = spec.config
    spec.config = function(plugin, opts)
      if orig_config then
        orig_config(plugin, opts)
      elseif opts ~= nil then
        local mod = prefix == "jb" and "jb" or prefix
        pcall(function()
          require(mod).setup(opts)
        end)
      end
      vim.cmd.colorscheme(active_colorscheme)
    end
  else
    spec.lazy = true
  end
  return spec
end

return {
  -- TokyoNight (default fallback)
  make_colorscheme_spec({
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      transparent = false,
      styles = {
        sidebars = "dark",
        floats = "dark",
      },
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
    end,
  }, "tokyonight"),

  -- Kanagawa
  make_colorscheme_spec({
    "rebelot/kanagawa.nvim",
    opts = {
      compile = true,
      undercurl = true,
      commentStyle = { italic = true },
      functionStyle = {},
      keywordStyle = { italic = true },
      statementStyle = { bold = true },
      typeStyle = {},
      transparent = false,
      dimInactive = false,
      terminalColors = true,
      theme = "wave",
      background = {
        dark = "wave",
        light = "lotus",
      },
    },
  }, "kanagawa"),

  -- JB (JetBrains)
  make_colorscheme_spec({
    "nickkadutskyi/jb.nvim",
    opts = {},
  }, "jb"),

  -- Oxocarbon
  make_colorscheme_spec({
    "nyoom-engineering/oxocarbon.nvim",
  }, "oxocarbon"),

  -- Nordic
  make_colorscheme_spec({
    "AlexvZyl/nordic.nvim",
    opts = {
      cursorline = {
        bold = false,
        bold_number = true,
        theme = "dark",
        blend = 0.85,
      },
      noice = {
        style = "classic",
      },
      telescope = {
        style = "flat",
      },
      leap = {
        dim_backdrop = false,
      },
      ts_context = {
        dark_background = true,
      },
      transparent = {
        bg = false,
        float = false,
      },
      swap_backgrounds = false,
      on_palette = function() end,
      on_highlight = function() end,
    },
  }, "nordic"),

  -- Vague
  make_colorscheme_spec({
    "vague-theme/vague.nvim",
    opts = {},
  }, "vague"),

  -- OneNord
  make_colorscheme_spec({
    "rmehri01/onenord.nvim",
    opts = {},
  }, "onenord"),

  -- Evergarden
  make_colorscheme_spec({
    "everviolet/nvim",
    name = "evergarden",
    opts = {},
  }, "evergarden"),

  -- Poimandres
  make_colorscheme_spec({
    "olivercederborg/poimandres.nvim",
    opts = {
      disable_background = false,
      disable_float_background = false,
      disable_italics = false,
    },
  }, "poimandres"),

  -- Color scheme switcher
  {
    "zaldih/themery.nvim",
    cmd = "Themery",
    opts = {
      themes = {
        { name = "TokyoNight Night", colorscheme = "tokyonight-night" },
        { name = "TokyoNight Storm", colorscheme = "tokyonight-storm" },
        {
          name = "Kanagawa Wave",
          colorscheme = "kanagawa-wave",
          before = [[require("lazy").load({ plugins = { "kanagawa.nvim" } })]],
        },
        {
          name = "Kanagawa Dragon",
          colorscheme = "kanagawa-dragon",
          before = [[require("lazy").load({ plugins = { "kanagawa.nvim" } })]],
        },
        {
          name = "Kanagawa Lotus",
          colorscheme = "kanagawa-lotus",
          before = [[require("lazy").load({ plugins = { "kanagawa.nvim" } })]],
        },
        {
          name = "JB",
          colorscheme = "jb",
          before = [[require("lazy").load({ plugins = { "jb.nvim" } })]],
        },
        {
          name = "Oxocarbon",
          colorscheme = "oxocarbon",
          before = [[require("lazy").load({ plugins = { "oxocarbon.nvim" } })]],
        },
        {
          name = "Nordic",
          colorscheme = "nordic",
          before = [[require("lazy").load({ plugins = { "nordic.nvim" } })]],
        },
        {
          name = "Vague",
          colorscheme = "vague",
          before = [[require("lazy").load({ plugins = { "vague.nvim" } })]],
        },
        {
          name = "OneNord",
          colorscheme = "onenord",
          before = [[require("lazy").load({ plugins = { "onenord.nvim" } })]],
        },
        {
          name = "Evergarden",
          colorscheme = "evergarden",
          before = [[require("lazy").load({ plugins = { "evergarden" } })]],
        },
        {
          name = "Poimandres",
          colorscheme = "poimandres",
          before = [[require("lazy").load({ plugins = { "poimandres.nvim" } })]],
        },
      },
    },
    keys = {
      { "<leader>ut", "<cmd>Themery<cr>", desc = "Color schemes" },
    },
  },
}
