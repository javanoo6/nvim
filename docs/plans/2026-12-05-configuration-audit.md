# Neovim Configuration Audit (2026-12-05)

Baseline: Neovim `v0.12.6`, 96 locked plugins in `lazy-lock.json`, 28 plugins loaded eagerly at startup.

## Security & Repo Hygiene (Urgent)

- [x] Remove `lua/plugins/license-key.txt` (tracked JetBrains personal license key) and `lua/plugins/draft.txt` (scratch prompt referencing `/home/konkov/...`)
  from Git, add both to `.gitignore`, and purge them from Git history (or rotate the key) if this repo is pushed or shared. (Untracked with `git rm --cached`
  and added to `.gitignore`; history rewrite/key rotation left to user.)

## Missing Plugins Worth Adding

- [x] **`folke/lazydev.nvim`** — Adds Neovim runtime and plugin LuaLS type definitions for editing `lua/util/*.lua` and `lua/plugins/*.lua`.
- [x] **`b0o/SchemaStore.nvim`** — Adds JSON and YAML schema autocomplete and validation to `jsonls` and `yamlls` (`package.json`, GitHub Actions, Docker
  Compose, Kubernetes, etc.).
- [x] **`nvim-treesitter/nvim-treesitter-context`** — Keeps the enclosing class/function/block header pinned at the top of the window; high value with
  `foldenable = false` (`lua/config/options.lua:81`). (`<leader>uc` toggle, `[C` jump.)
- [x] **`Wansmer/treesj`** — One-key Treesitter split/join for argument lists, arrays, structs, and blocks across Java, Go, Python, TS, and JSON. (`<leader>cj`
  toggle, `<leader>cJ` recursive.)
- [x] **`windwp/nvim-ts-autotag`** — Auto-closes and auto-renames HTML, JSX, TSX, Astro, and XML tags (parsers and `nvim-autopairs` are already present).
- [x] **`brenoprata10/nvim-highlight-colors`** — Inline color previews for CSS, Astro, TSX, and hex colors in `lua/plugins/ui.lua`.
- [x] **`stevearc/overseer.nvim`** *(optional)* — Async build and task runner for Maven, Gradle, Go, and Make with Trouble/quickfix integration. (`<leader>T*`
  group.)
- [x] **`mistweaverco/kulala.nvim`** *(optional)* — Native `.http` REST client for testing Java/Go/Python APIs inside Neovim. (Skipped: user writes E2E tests
  directly.)

## Startup Performance (28 -> 12 Eager Plugins)

- [x] Decouple `lua/plugins/intellij-lsp.lua` (`lazy = false`) from eager `nvim-dap` and `nvim-lsp-file-operations` dependencies; currently they pull all 6 DAP
  plugins (`nvim-dap`, `nvim-dap-ui`, `nvim-dap-go`, `nvim-dap-python`, `nvim-dap-virtual-text`, `nvim-nio`), `neo-tree.nvim`, `nvim-window-picker`, and
  `snacks.nvim` on every launch.
- [x] Stop `lua/plugins/projects.lua` (`event = "VimEnter"`) from eagerly loading `telescope.nvim` and `telescope-fzf-native.nvim` at startup.
- [x] Add `event = "VeryLazy"` to `mason-tool-installer.nvim` in `lua/plugins/mason.lua:13` so `mason.nvim` does not load eagerly under
  `defaults.lazy = false` (`lua/config/lazy.lua:59`).
- [x] Add `event = "LazyFile"` to `nvim-treesitter-textobjects` in `lua/plugins/treesitter.lua:108`.

## Archived or Redundant Plugins

- [x] Replace archived `stevearc/dressing.nvim` (`lua/plugins/ui.lua:349`) with `folke/snacks.nvim` (`snacks.input` / `snacks.picker`), which is already
  installed in `lua/plugins/editor.lua:282`; optionally evaluate consolidating `nvim-notify`, `indent-blankline.nvim`, `lazygit.nvim`, and `toggleterm.nvim`
  onto `snacks.nvim`. (Consolidated `dressing.nvim`, `nvim-notify`, `indent-blankline.nvim`, and `toggleterm.nvim` onto `snacks.nvim`; kept `lazygit.nvim`
  for custom focus/layout/config helpers.)
- [x] Replace unmaintained `ahmedkhalf/project.nvim` (`lua/plugins/projects.lua:6`) or consolidate it with the repo's custom `lua/util/frequent_roots.lua`. (
  Kept
  both: `project.nvim` + manual dirs cover non-Git directories too.)
- [x] Evaluate replacing `numToStr/Comment.nvim` (`lua/plugins/coding.lua:18`) with native Neovim `gc`/`gcc` + `folke/ts-comments.nvim` (keep `Comment.nvim`
  only if `gb`/`gbc` block comments are actively used). (Kept `Comment.nvim`: block comments are needed.)
- [x] Evaluate Neovim 0.12's built-in `nvim.undotree` (`:packadd nvim.undotree`) against `mbbill/undotree` (`lua/plugins/undotree.lua:5`). (Kept
  `mbbill/undotree`: built-in lacks diff/timestamps and has an upstream `Invalid buffer id` bug on close.)
- [x] Check whether `j-hui/fidget.nvim` (`lua/plugins/lsp.lua:19-23`) is still needed since `progress.poll_rate = false` and `noice.nvim` also disables LSP
  progress. (Removed from `lua/plugins/lsp.lua`.)

## Runtime & Maintenance Improvements

- [x] Debounce startup highlight refreshes in `lua/config/autocmds.lua:110-142` into a single helper instead of firing 3 `vim.defer_fn(..., 20)` timers across
  `ColorScheme`, `VimEnter`, `UIEnter`, `VeryLazy`, and `vim.schedule`.
- [x] Avoid synchronous `vim.fn.system({ "zsh", "-lc", ... })` in `ruby_rubocop_available` (`lua/plugins/formatting.lua:62`), which can stall the UI on cold RVM
  startup.
- [x] Test and prune compatibility patch removal candidates tracked in `docs/core/compatibility-patches.md` (starting with
  `lua/neotest-java/core/result_builder.lua`). (Pruned `lua/neotest-java/core/result_builder.lua`; `file_checker.lua` and `root_finder.lua` still needed.)
- [x] *(Optional modernization)* Consider migrating from `nvim-cmp` (8 `cmp-*` plugins + `lspkind` + `cmp-buffer` monkey-patch) to `saghen/blink.cmp` if you
  want faster Rust fuzzy matching and less completion glue. (Migrated to `saghen/blink.cmp` `v1.*` with `LuaSnip` preset, `lazydev` provider,
  `util/completion_buffers.lua`, and native auto-brackets/signature/cmdline.)
