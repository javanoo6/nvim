# Files, Roots, Sessions and Tooling

Part of [session context](session-context.md). Neo-tree, Oil, Telescope scope, root detection, sessions, focus-help popups, non-Java language tooling, quality
gate.

## Explorer & Telescope

- Scope split: `<leader>e` / `<leader><space>` / `<leader>ff` / `<leader>fg` use remembered explorer cwd; `<leader>E` / `<leader>fF` / `<leader>fG` use project
  root.
- Telescope grep defaults to literal (`--fixed-strings`): `<leader>fg`, `<leader>fG`, `<leader>fe`. Regex grep is explicit: `<leader>f/`, `<leader>f?`,
  `<leader>fE`. Ignored-file literal grep (`--fixed-strings --no-ignore`): `<leader>fi`, `<leader>fI`.
- Telescope file, grep, buffer, recent-file, resumed, and project searches under `<leader>f` allow 5,000 selectable rows via the internal
  `temp__scrolling_limit` option. The builtin defaults also apply when the same pickers are opened elsewhere, including the global scratch-file list.
- Ignored-file grep (`<leader>fi`, `<leader>fI`) waits 80 ms after the selection settles before loading a preview. This reduces file reads and cached
  preview buffers during key repeat.
- After a search finishes, Telescope's prompt counter shows your position among the matches and updates as you move.
- Neo-tree closes on `file_opened` (including splits/window-picker), starts floating preview automatically (`P` toggles, `l` focuses, Snacks renders Kitty
  images, `use_image_nvim = false`, and [lua/util/neotree_preview.lua](../../lua/util/neotree_preview.lua) reads unloaded files directly from disk instead of
  calling `bufadd`/`bufload` so browsing does not attach LSP/gitsigns/linters or load directory buffers), toggles directories on `<CR>` (expanding single-child
  chains on open, collapsing on close), maps `<Left>` to collapse an expanded directory or jump to its parent and `<Right>` to expand a directory (following
  single-child chains) or move to its first child, ties sidebar cwd to global cwd, and does not auto-follow on buffer switch. Reopen reveals the current file by
  default (`<leader>ue` toggles and persists). Details: [neo-tree-cwd-behavior.md](neo-tree-cwd-behavior.md).
- `<C-y>` in normal buffers and `Y` / `<C-y>` in Neo-tree copy the absolute path (clipboard with unnamed-register fallback).
- Oil restores `dd`/`p` delete/change behavior for moving entries.

## Roots & Sessions

- Shared root policy lives in [root-detection-policy.md](root-detection-policy.md). Navigation resolves roots uncached; lualine uses `util.statusline_root` (1s
  label cache invalidated on writes/renames/cwd/LSP/focus).
- `project.nvim` runs in `manual_mode = true` (no auto-`cd` on file open; keeps upstream LSP-first defaults).
- `util.frequent_roots` (`<leader>hm`) manages manual directories only, using locked atomic JSON updates while preserving legacy fields.
- `auto-session` stops LSP clients before non-startup restores (`lsp_stop_on_restore = true`).
- Per-session companion JSON (`*x.vim`) persists:
    - Bufferline pins and display order (`util.bufferline`), plus stale-pin cleanup on `<leader>bp` / buffer delete.
    - DAP source breakpoints (`util.session_breakpoints`: path, line, conditions, log messages; clears on empty/legacy sessions; does not load DAP on save if
      unused).
- `util.session_branch` starts auto-session's Git watcher even without an existing saved session, supporting nested cwds and worktrees, and closes focusable
  floating windows (including `snacks.terminal` and LazyGit) in `pre_restore_cmds` so session restores open files in normal windows rather than leftover floats
  (`tests/session_workspace.lua`).
- [lua/util/session_scrub.lua](../../lua/util/session_scrub.lua) strips invalid `includeformatexpr`, orphaned `winmin*` lines, and trailing garbage after the
  canonical `unlet SessionLoad` / `" vim: set ft=vim :` footer from the exact managed session file (writing atomically) on save/restore, serializes
  `auto-session.save_session` with a `.save.lock` directory to prevent concurrent multi-instance `mksession!` overwrites, wraps
  `auto-session.restore_session_file` to catch `rshada!` failures on corrupted `.vim.shada` files, remove the broken managed file, warn, and retry restore
  without ShaDa (`tests/session_scrub.lua`), and wipes Neo-tree buffers on `pre_save_cmds`, `post_restore_cmds`, and `neo_tree_window_before_open` to prevent
  `E95: Buffer with this name already exists` collisions (`tests/session_neotree.lua`).

## Non-Java Languages, Formatting & Linting

- **Python:** `<leader>p*` manages venvs (`ps`/`pc`/`pr`/`pi`/`pI`/`pe`); see [python-venv-behavior.md](../python/python-venv-behavior.md). `venv-selector`
  keeps `override_notify = false` so Noice's `vim.notify` stays intact. Pyright uses `vim.lsp.config("pyright", ...)` (PATH first, Mason fallback;
  `:PyrightInfo`) and restarts on venv switch (`util.python_lsp`). Separate `pylsp` + `pylsp-rope` (via local `util.mason_registry`) provides Rope refactor
  actions only (`util.python_refactoring`). Formatting uses the standalone IntelliJ jar; linting uses `ruff`.
- **Ruby:** RVM-backed via [lua/util/ruby.lua](../../lua/util/ruby.lua) (`.ruby-version`/`.ruby-gemset` or fallback `3.2.5`, optional `.env` `BUNDLE_GEMFILE`).
  Conform runs `rubocop_rvm` (`bundle exec rubocop -x --force-exclusion` when Gemfile exists).
- **Go:** `gopls` uses nvim-lspconfig's callback root resolver. Neotest uses `gotestsum v1.13.0` (`util.neotest_golang`) with upward-only `go.work`/`go.mod`
  root detection (no slow recursive fallback).
- **JS/TS:** `ts_ls`, `eslint_d` (`nvim-lint`), Prettier (Conform).
- **Shell/Helm/Markdown/Lua:** BashLS owns Bash/POSIX ShellCheck diagnostics; `nvim-lint` runs ShellCheck for Zsh. `util.helm_filetype` assigns `helm` /
  `yaml.helm-values` only inside charts with `Chart.yaml`/`Chart.yml`. Markdown linting uses Mason `markdownlint-cli2` + Node on PATH. Selene runs from repo
  root so `selene.toml` + `vim.yml` apply. LuaLS workspace settings live in `.luarc.json` + `lua/plugins/lsp.lua`.
- **Formatting & Linting Policy:** Format-on-save skips buffers with diagnostic errors from any namespace (warns once per unchanged error state); auto-save
  still writes. Timeouts: `30000ms` for interactive IntelliJ formatting, `10000ms` for Ruby/RuboCop/Astro/C/C++, `500ms` otherwise. `:FormatterInfo`,
  `:FormatterDaemonStop` / `./scripts/stop-formatter-daemons.sh`. `:FormatDir` (`util.format_dir`) discovers asynchronously via `fd`/`fdfind`, formats
  sequentially with a `180000ms` per-file timeout, bypasses `snacks.bigfile` overrides (and suppresses autocmds when loading throwaway buffers so
  bigfile/Obsidian
  hooks do not interfere), and skips modified buffers; `:FormatDirCancel` stops after the active file. `nvim-lint` skips missing executables and runs debounced
  `BufReadPost` lint inside `nvim_buf_call()` for the original buffer.

## Focus-Help Popups, DAP & UI Details

- `util.focus_help` renders one nonfocusable top-right shortcut popup at a time in Normal mode for Aerial, Undotree, Quicker/quickfix, Glance, Trouble,
  Diffview, Neotest summary, Neo-tree, Oil (`gH` toggles per tool), and DAP panes (`?` toggles).
- `util.debug_ui` owns `nvim-dap-ui` for all adapters (Stack left; bottom toggles Locals/Watches vs Console/REPL via `<Tab>` / `<leader>dr`).
  `util.java_launch.setup` limits IntelliJ's auto-open output panel to non-debug runs (`noDebug = true`).
- `util.neotest_output_guard` caps Neotest output/output_panel reads at 2 MiB (`vim.g.neotest_output_max_bytes`), keeping head, tail, and full temp-file path.
- `neotest-java` local shadows: `file_checker.lua` and `root_finder.lua` only (Maven/Gradle roots; `result_builder.lua` was pruned).
- `util.neotest_failed` (`<leader>tF`) reruns failed positions in active scope.
- Lualine uses ASCII diagnostic/diff labels (`E:`, `W:`, `I:`, `H:`, `+`, `~`, `-`) and a colored `●` for Java IntelliJ status (red/yellow/green). Bufferline
  slant separators follow `TabLine*` highlights.

## Plugins & Quality Gate

- Plugin management lives under `<leader>P` (`<leader>Pl` Lazy); `lazy.nvim` rocks support is disabled; bootstrap checks clone exit status and raises a startup
  error on failure (`tests/lazy_bootstrap.lua`).
- `make check` runs Mason `stylua --check`, `selene`, `make check-compatibility`, and isolated headless suites (no tool installs or LSPs).
- Optional live E2E tests live in [tests/e2e/README.md](../../tests/e2e/README.md).
- Patch contracts and verified revisions live in [compatibility-patches.md](compatibility-patches.md).
