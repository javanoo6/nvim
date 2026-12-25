-- ./lua/plugins/mason.lua

-- Mason: Package manager for LSP servers, DAP, linters, formatters
return {
  {
    "williamboman/mason.nvim",
    cmd = "Mason",
    opts = {
      registries = { "lua:util.mason_registry", "github:mason-org/mason-registry" },
    },
  },
  {
    "williamboman/mason-lspconfig.nvim",
    event = "VeryLazy",
    dependencies = { "williamboman/mason.nvim" },
    opts = function()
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
        "ruff",
        "ts_ls",
      }
      if not require("util.clangd_bootstrap").supported() then
        servers[#servers + 1] = "clangd"
      end
      return {
        ensure_installed = servers,
        automatic_enable = {
          exclude = { "pyright", "pylsp", "jdtls", "clangd" },
        },
      }
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    event = "VeryLazy",
    cmd = { "MasonToolsInstall", "MasonToolsUpdate", "MasonToolsClean" },
    dependencies = { "williamboman/mason.nvim" },
    init = function()
      require("util.selene").setup()
    end,
    opts = {
      ensure_installed = {
        "stylua",
        {
          "clang-format",
          condition = function()
            return vim.fn.executable("clang-format") == 0
          end,
        },
        {
          "selene",
          condition = function()
            return not require("util.selene").source_install() and vim.fn.executable("selene") == 0
          end,
        },
        "bash-language-server",
        "json-lsp",
        "yaml-language-server",
        "typescript-language-server",
        "pyright",
        "python-lsp-server",
        "ruff",
        "prettier",
        "eslint_d",
        "shellcheck",
        "markdownlint-cli2",
        "yamllint",
        "golangci-lint",
        "gopls",
        "gofumpt",
        "goimports-reviser",
        "golines",
        "delve",
        "debugpy",
      },
    },
  },
}
