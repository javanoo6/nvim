# File, Root and Explorer Decisions

Part of [session context](session-context.md). Neo-tree, Telescope scope, root detection, sessions, frequent roots.

## File / Root / Explorer Decisions

- `<C-y>` in a normal file buffer copies its absolute path, matching Neo-tree's
  `Y` (Shift-y). Both use the clipboard helper with unnamed-register fallback.
- Neo-tree and file finding are split by scope:
  `<leader>e` uses current explorer cwd, `<leader>E` uses project root.
- Telescope grep defaults to literal ripgrep matching for the main grep keys:
  `<leader>fg` cwd, `<leader>fG` root, and `<leader>fe` by extension all pass
  `--fixed-strings`. Regex grep is explicit on `<leader>f/` cwd,
  `<leader>f?` root, and `<leader>fE` by extension.
- Ignored-file literal grep is explicit on `<leader>fi` cwd and `<leader>fI`
  root. These pass `--fixed-strings --no-ignore` so ripgrep searches files
  skipped by repo `.gitignore` rules.
- Neo-tree sidebar cwd is intentionally tied to global cwd to avoid stale
  tab-local reopen behavior.
- Neo-tree closes in the active tab after opening a file, including split and
  window-picker opens, through its `file_opened` event. Directory expansion and
  previews keep the tree open; opening a new tab leaves the original tab's tree.
- Neo-tree's filesystem tree starts its floating preview automatically after
  the first render of each new tree window. Moving the selection updates the
  preview; `P` toggles it, and `l` focuses it. Turning it off stays effective
  through redraws until the tree is closed and reopened. Snacks renders image
  previews in terminals supporting Kitty graphics, including Kitty.
- Neo-tree does not auto-follow the current file on buffer switches. In large
  monorepos this keeps the sidebar/root stable while opening buffers; scope
  changes stay explicit via `<leader>e`, `<leader>E`, or `.` inside Neo-tree.
- Neo-tree reopen behavior reveals the current file by default when opened via
  `<leader>e` or `<leader>E`, without enabling full `follow_current_file`.
  `<leader>ue` toggles that reveal-on-open preference and persists it across restarts.
- `project.nvim` runs in manual mode. Opening files, including Python files in
  nested monorepo packages, must not auto-`cd` the session; use explicit root
  changes instead.
  Its explicit detection keeps upstream LSP-first ordering and stock markers;
  it does not use `util.root_patterns`. The shared statusline/navigation helper
  remains marker-first and honors explicit cwd narrowing. Navigation resolves
  roots without a cache. The statusline alone uses `util.statusline_root`, a
  single-entry 1-second label cache keyed by buffer/name and all cwd scopes.
  Writes, renames, cwd changes, LSP attach/detach, and focus invalidate it;
  external marker/workspace changes appear after expiry on the next refresh.
  The policy is in `docs/core/root-detection-policy.md`.
- `util.frequent_roots` now manages manual directories only (`<leader>hm`).
  Inactive project tracking/picking and unused exports were removed. Legacy
  `pinned` entries still load as manual dirs; project/history and unknown JSON
  fields are preserved during manual saves. Edits read the latest data under
  a directory lock and replace the JSON atomically. If a crash leaves a
  `frequent-roots.json.lock` directory in `stdpath("data")`, remove it after
  confirming no editor is updating the list.
- Helm detection is centralized in `util.helm_filetype`: only files in a chart
  containing `Chart.yaml` or `Chart.yml` receive Helm-specific filetypes.
  Templates use `helm`; chart-root metadata/values use `yaml.helm-values`.
  Nested charts use their nearest owning chart, and unrelated templates/values
  stay with ordinary detection.
- Mergetool startup and diff-buffer hooks share one augroup ID so creating the
  latter cannot clear the former's `VimEnter` mapping setup.
- `auto-session` treats non-startup restores as LSP workspace boundaries:
  `lsp_stop_on_restore = true` stops attached LSP clients before restoring a
  different session, including Git branch auto-restores. Restored buffers then
  attach fresh clients for the branch contents instead of carrying old workspace
  state across branches.
- Session saves include Bufferline pins and display order as path-based JSON in
  auto-session's companion `*x.vim` file. `util.bufferline` captures this through
  `save_extra_data` and reapplies it in `post_restore_cmds`, after native session
  events and Bufferline's one-shot restore have finished. Each cwd/branch owns
  its pins/order; repeated restores and restarts recover both. Legacy sessions
  without metadata restore without pins instead of inheriting another branch's
  state. Existing pin state becomes durable on the next session save; lost pins
  cannot be recovered from older session files. This does not enable broad
  `sessionoptions+=globals` persistence.
- `util.session_branch` starts auto-session's Git watcher even when startup finds
  no saved session. It resolves HEAD via `git rev-parse --git-path HEAD` with
  absolute paths, supporting nested cwd and worktrees, rearms on global cwd
  changes, and closes stopped watcher handles. Upstream still owns branch save,
  modified-buffer confirmation, and restore behavior. A branch without a saved
  session retains the current buffers until a session is saved for it.
  `tests/session_workspace.lua` exercises actual branch notifications from a
  fresh workspace, repeated branch/manual restores, a separate Neovim process,
  unpinning, legacy sessions, nested cwd, worktrees, and leaving Git.
- `util.session_breakpoints` saves DAP source breakpoints in the same per-session
  companion JSON as pins/order. Absolute paths and current sign line numbers are
  saved with conditions, hit conditions, and log messages; adapter IDs and
  verification state are discarded. Restore replaces the previous workspace's
  breakpoints, including when the saved set is empty or a legacy session has no
  breakpoint metadata. Existing files outside the listed buffer set are loaded
  unlisted to place signs; missing files and lines beyond EOF are skipped.
  Saving without DAP usage does not load the debugger. Restoring a nonempty set
  loads DAP but does not launch an adapter/program. Existing saved sessions gain
  breakpoint metadata on their next save. `tests/session_workspace.lua` covers
  fresh-process and branch restoration, clearing, unlisted files, and stale paths.
- `auto-session` scrubs invalid `setlocal includeformatexpr=...` lines from
  saved session files, plus orphaned `winminheight`/`winminwidth` restore lines
  whose saved script-local variables are absent, before restore and after save.
  This keeps `sessionoptions+=localoptions` enabled while avoiding restore
  failures from stale or plugin-generated session state that Neovim does not
  recognize.
  [lua/util/session_scrub.lua](../../lua/util/session_scrub.lua)
  cleans only the exact managed file: `SourcePre` supplies the restore path,
  and `v:this_session` supplies the path after `:mksession`. The source hook is
  installed before auto-session setup so it also covers startup restoration.
  Old sessions are repaired when next restored; there is no eager migration or
  repeated directory scan. Clean files are read but not rewritten. Files outside
  auto-session's configured root are excluded. The installed restore hook passes
  a display name, so the source event avoids guessing escaped/branch filenames.
  [tests/session_scrub.lua](../../tests/session_scrub.lua)
  exercises actual auto-session save/restore with disposable files, invalid
  options/orphaned restores, valid paired restores, special names, failed writes,
  and zero reads of unrelated sessions.
  Local synthetic profiling (10 runs, 1,000 lines per file) measured mean cleanup
  costs for 10/100/500 saved sessions at 2.410/22.155/110.160 ms before and
  0.284/0.282/0.234 ms after. These are scrubber costs on warm local storage,
  not complete startup/restore timings. Validation did not rewrite user sessions.
- Neo-tree `Y` copies the selected absolute path to the `+` clipboard register
  when available and falls back to the unnamed register with a warning when the
  system clipboard is unavailable.
- Root detection policy is documented separately in
  [docs/core/root-detection-policy.md](root-detection-policy.md).
- Python actions live under `<leader>p`: `ps` select venv, `pc` create venv,
  `pr` recreate venv, `pi` install default deps into the active venv, `pI`
  prompt for custom `pip install ...` args. Python terminals inherit the
  selected env, the current env name is shown in lualine for Python buffers,
  and Python LSP clients are restarted on venv switch so Pyright picks up the
  new interpreter. There is a repo-local extra search for managed envs under
  `~/.local/share/nvim/python-venvs`. That search uses an explicit resolved
  `fd`/`fdfind` path at startup so env discovery does not depend on the shell
  `PATH` that launched Neovim.
- Python venv activation preserves the DAP adapter's Mason `debugpy` interpreter.
  Only the debugged program follows the selected `VIRTUAL_ENV` (unless a launch
  configuration overrides `python`/`pythonPath`). Do not rerun `dap-python.setup()`
  with the project interpreter: project venvs may not contain debugpy, and repeated
  setup also duplicates default launch configurations.
- When a Python venv is activated, `${project_root}/.env` is loaded into
  Neovim's process environment if present. New terminals, neotest runs, and
  other future jobs spawned by Neovim inherit those variables.
  The loader appends `.env` PATH directories after the inherited PATH to keep
  the selected venv and system tools available; only PATH supports `$PATH` /
  `${PATH}` expansion. On the next activation it removes those added directories
  and restores previous values of other loaded variables unless changed since.
  After cleanup it explicitly puts the selected interpreter's bin directory
  first, including when switching to an env previously added by `.env`.
  Neotest guards Go discovery by filename and executable availability before
  invoking upstream `is_test_file`, so Python tests do not require Go.
- Plugin management moved to `<leader>P`; `<leader>Pl` opens Lazy.
- Lazy.nvim rocks support is disabled because no configured plugin requires
  luarocks/hererocks.
- Lazy bootstrap checks both Git clone exit status and process-launch failures.
  Failure aborts initialization before adding the failed path or loading Lazy,
  with the destination, original Git error, and a retry hint. It raises a startup
  error without waiting for a keypress or forcibly exiting Neovim. Existing
  installations still skip cloning. `tests/lazy_bootstrap.lua` checks failure,
  missing Git, successful installation, and the installed-manager path using
  disposable data directories and a fake Git executable.
- Python linting uses `nvim-lint` with `ruff`, but local lint startup now
  skips any linter whose executable is missing instead of surfacing `ENOENT`
  when opening a buffer before Mason or a venv provides that tool.
- Lua linting uses `nvim-lint` with Selene, but Selene is launched from the
  repo root so the local `selene.toml` and `vim.yml` stdlib are visible and
  `vim` is not flagged as an undefined global.
- Markdown linting uses Mason's standard `markdownlint-cli2` launcher with
  Node.js on Neovim's `PATH`. See [prerequisites](prerequisites.md).
- BashLS supplies ShellCheck diagnostics and quick fixes for Bash and POSIX
  shell buffers. `nvim-lint` runs ShellCheck for Zsh.
- JavaScript and TypeScript support uses Treesitter for syntax, `ts_ls` for
  LSP, `eslint_d` through `nvim-lint`, and Prettier through Conform for
  `javascript`, `javascriptreact`, `typescript`, and `typescriptreact`.
- Ruby support uses RVM rather than Mason for gem-backed tooling. Ruby LSP,
  syntax diagnostics, and RuboCop formatting run through the project
  `.ruby-version`/`.ruby-gemset` when present, otherwise RVM Ruby `3.2.5`.
  Project `.env` can set `BUNDLE_GEMFILE` for projects whose Gemfile is not at
  the Ruby root. The helper lives in
  [lua/util/ruby.lua](../../lua/util/ruby.lua).
- Ruby formatting uses Conform with RuboCop through RVM. Projects with a Gemfile
  run `bundle exec rubocop -x --force-exclusion`; standalone Ruby files use
  `rubocop -x --force-exclusion`. This is layout-only autocorrection on save,
  not full RuboCop `-a`/`-A` cleanup.
- Pyright provides Python type checking and language features.
  `util.python_lsp` restarts it on virtualenv activation so it sees the new
  interpreter. A generation guard ignores superseded restart callbacks.
- Python refactoring actions come from a separate `pylsp` client with
  `pylsp-rope`, alongside Pyright.
  `util.python_refactoring` disables other pylsp plugins and removes unrelated
  advertised capabilities so completions, navigation, rename, linting, and
  formatting retain their existing providers. Pyright restarts leave this
  refactoring client enabled. `<leader>ca` / `<A-CR>` offers
  `Inline method/variable/parameter` on a resolvable symbol; select code for
  extract method/variable actions. Inline can replace all calls and remove the
  original definition. Rope actions are command-backed, so the picker has no
  diff preview before execution.
  Mason's local `lua:util.mason_registry` installs `python-lsp-server` 1.15.0
  and `pylsp-rope==0.1.17` in the same managed venv.
  The package spec is `util.mason_pylsp`; reinstalls preserve the extension.
- gopls inherits nvim-lspconfig's callback-based root resolver, including Go
  workspace/module/Git and dependency-source handling, rather than a legacy
  return-value-only `root_pattern()` override.
- Python formatting uses the standalone IntelliJ jar by user request, as do
  Markdown, XML, and YAML (`.yaml` / `.yml`). Ruff remains configured for linting.
- `FormatDir` uses `fd`/`fdfind` with explicit directory excludes instead of a
  manual Lua recursive walker. It includes hidden files, respects ignore files
  such as `.fdignore`, and filters candidates through Conform's configured
  filetypes.
- Directory discovery runs asynchronously, followed by one asynchronous Conform
  request at a time. `:FormatDirCancel` stops after the active request completes;
  overlapping directory runs are rejected. Modified buffers are skipped, and
  Conform rejects stale results if a buffer changes during its request. Successful
  edits are written with format-on-save suppressed; failed writes retain the
  modified buffer. Unchanged files count as skipped. Tests use disposable files
  and real subprocesses.
- `nvim-lint` still runs immediately after writes, but `BufReadPost` linting is
  debounced briefly so opening many files does not start expensive linters all at
  once.
- Debounced linting runs through `nvim_buf_call()` for the original event buffer,
  because `nvim-lint`'s `try_lint()` targets the current buffer. Without that,
  delayed Markdown lint jobs can attach markdownlint diagnostics to a newly
  opened Java buffer.
- Completion source ordering is filetype-aware: Markdown/text/gitcommit and
  shell/YAML prefer path-aware sources before buffer words, Python keeps LSP and
  signature help first. `util.completion_buffers` restricts buffer-word indexing
  to the current buffer and visible splits in the current tab, current first,
  deduplicated, excluding special buffers. It caps each buffer at 512 KiB and
  the total at 1 MiB. Hidden session buffers are no longer completion sources.
  Search-line completion uses the same bounds with a 1-character threshold.
- `cmp-buffer` is patched at runtime in
  [lua/plugins/completion.lua](../../lua/plugins/completion.lua#L38)
  so its async/on-lines indexer clamps requested line ranges to the live buffer
  line count and uses non-strict line reads. This prevents completion indexing
  from surfacing `Index out of bounds` errors when a buffer changes while the
  source is indexing.
- LuaLS workspace settings live in `.luarc.json`, with Neovim-side defaults in
  `lua/plugins/lsp.lua`: LuaJIT, the `vim` global, runtime libraries, and disabled
  third-party workspace prompts. External projects with their own LuaLS workspace
  configuration retain it.
- Local config quality checks are exposed through `make check`, which runs
  Mason-managed `stylua --check` and `selene` against `init.lua`, `lua/`,
  `after/`, and `tests/`, then `make check-config` for isolated regressions.
  The regression runner uses installed plugins/parsers without installing tools
  or launching LSPs. Selene uses the repo-local [vim.yml](../../vim.yml)
  standard library so the Neovim `vim` global is accepted.
- Optional interactive regressions live in
  [tests/e2e/README.md](../../tests/e2e/README.md).
  The Python runner uses dedicated MCP servers and disposable PTY editors,
  preserves evidence, and disables automatic plugin/tool installation. It is
  separate from `make check`; language cases launch real servers and tests.
  The `layout` suite preserves confirmed Russian-input anomalies as failing
  parity assertions until those defects are resolved.
- [docs/core/compatibility-patches.md](compatibility-patches.md)
  records internal patches, verified plugin revisions, checks, removal criteria,
  and live workflow limits. `make check-compatibility` checks installed contracts
  and patch behavior; it is also included in `make check-config` / `make check`.
  A changed plugin revision requires reviewing/updating the registry, and tracked
  Lua edits inside the covered plugin checkouts must be documented rather than
  silently treated as upstream code. These checks launch no language servers,
  debuggers, or test processes.
- Go Neotest uses `gotestsum v1.13.0`, pinned in the neotest-golang build hook
  and `util.neotest_golang` owns adapter construction. Root detection searches
  upward for the nearest `go.work` or `go.mod` only. Upstream's recursive
  fallback blocked the editor for roughly 10 seconds when opening unrelated
  files such as `.semgrepignore` in a large non-Go repo. Parent directories
  without a Go marker no longer aggregate descendant modules automatically;
  open a module or add a `go.work` to define that workspace explicitly.
  `tests/neotest_scope.lua` rejects recursive scans during repeated root probes
  and checks module/workspace detection and switching between projects.
  The gotestsum pin is independent of `lazy-lock.json`. Its upstream
  [go.mod](https://github.com/gotestyourself/gotestsum/blob/v1.13.0/go.mod)
  requires Go 1.24.0; local validation used Go 1.25.6. Installation retains Go's
  normal GOBIN/GOPATH destination. Missing Go, launch/wait errors, and nonzero
  exits raise a Lazy build error with the pinned target, process output when
  available, and `:Lazy build neotest-golang` retry guidance. Offline checks live
  in `tests/gotestsum_build.lua`; disposable fresh-install checks verified the
  adapter's default JSON/verbose/race flags with passing and failing Go tests.
- Neotest has a repo-local failed-test rerun helper at
  [lua/util/neotest_failed.lua](../../lua/util/neotest_failed.lua).
  `<leader>tF` reruns currently failed test positions from Neotest's cached
  results, limited to the active test scope/project root.
- `nvim-dap-ui` is the shared debugger UI for Java, Go, Python, and other DAP
  adapters. [lua/util/debug_ui.lua](../../lua/util/debug_ui.lua)
  owns setup and lifecycle; IntelliJ's combined debug panel/listeners are disabled.
  Stack stays on the left (select a frame to inspect its locals). The bottom
  defaults to Locals/scopes with Watches alongside. `<Tab>` in a debug pane or
  `<leader>dr` anywhere switches to Console: interactive DAP REPL plus integrated
  terminal output. Adapter `output` events appear in the REPL; adapters requesting
  an integrated terminal use the output pane. External-terminal output remains
  external. The chosen bottom view survives closing/reopening during this session.
- `<leader>du` toggles the complete UI; `<leader>dU` keeps it open on exit;
  `<leader>df` opens it and focuses the current source frame. It opens on stops
  without taking source focus, and closes after the last session terminates by
  default. Watches survive closing/reopening. Variable visibility after exit is
  managed by dap-ui; terminated values are not a saved snapshot.
- `util.java_launch.setup` guards IntelliJ run's global first-output listener:
  only ordinary `intellij_jvm` runs (`noDebug = true`) auto-open IntelliJ output.
  Java/Python/Go and other debug sessions use the shared DAP Console without
  opening a duplicate output window. Manual output access remains available.
- Aerial's outline shows `util.aerial_help` hints for symbol jumps, source
  scrolling, splits, and folds. `gH` toggles them and `?` retains full help.
  Hints reflect local close-on-select and standard down/up navigation.
- Undotree's history tree shows `util.undotree_help` hints for state restore,
  undo/redo, saved states, diff markers, and returning to the editor.
  `gH` toggles the popup; `?` retains the plugin's built-in help.
- Quickfix/Quicker panes show `util.quicker_help` hints, including editable
  results, applying changes, and context expansion. Location-list windows get
  `:l*` navigation/history commands instead of `:c*`. `gH` toggles the popup.
- Glance shows separate results-list and source-preview hints through
  `util.glance_help`, including detached floating views. `gH` toggles them in
  either pane. The preview is detected by its window highlight, so ordinary
  source windows do not acquire Glance hints. Its popup uses zindex 60 above
  Glance; dialogs with focus still hide it.
  Results-list hints explicitly show Ctrl-u scrolling the preview up five lines
  and Ctrl-d down five lines. Focused-preview hints show j/k down/up and native
  Ctrl-u/Ctrl-d half-page scrolling.
- Trouble diagnostics, symbols, calls, and references panes show shared
  hints via `util.trouble_help`; `gH` toggles them and `?` keeps full help.
- Diffview shows contextual shortcut hints via `util.diffview_help` in its
  file/history panels and active diff windows, including local merge mappings.
  `gH` toggles hints; `g?` retains full help. File-open hooks refresh hints.
- Neotest summary shows a `Neotest keys` popup via `util.neotest_help`.
  `gH` toggles it; `?` retains full help. Hints include run/debug, marked
  tests, output, stop, targets, and failure navigation.
- Neo-tree and Oil show matching shortcut popups in Normal mode, supplied by
  `util.explorer_help` and registered from `config.autocmds`. `gH` toggles each
  explorer's popup independently for the current Neovim session. Existing full
  help remains `?` in Neo-tree and `g?` in Oil. Popups do not take focus and hide
  in source, other dialogs, or insert mode. All three tools share one popup via
  `util.focus_help`, so switching tools replaces the hints instead of stacking.
  Neo-tree hints explicitly show Ctrl-u/Ctrl-d scrolling its preview up/down ten
  lines from the tree, and j/k moving down/up after `l` focuses the preview.
- A compact, nonfocusable `DAP keys` popup appears at the upper right while a
  DAP pane has Normal-mode focus. It hides in source, prompts, and insert/terminal
  mode. `?` in a pane toggles the popup for the current Neovim session; it is
  enabled on startup. `util.debug_help` supplies DAP hints; `util.focus_help`
  owns the shared popup renderer and focus hooks.
- Debug-pane Normal keys: `e` evaluate prompt, `w` add-watch prompt, `dd` remove
  watch, `E` edit value/watch, Enter expand/select, `c` continue, `n` step over,
  `s` step into, `o` step out, `p` pause, `t` terminate, `q` close the whole UI.
  `i` also steps into in Stack/Locals; in REPL/Watches it retains insert mode.
  `j/k` keep standard movement. Use `<Esc>` to leave Console insert/terminal mode
  before pane shortcuts. `<leader>de` evaluates the source expression/selection
  through dap-ui, retaining IntelliJ's dotted/call-chain extraction in Normal mode.
  Expression syntax and evaluation/stepping support depend on the adapter.
  Virtual text (including secret masking) remains configured; source jumps avoid
  debugger panes, IntelliJ output, and the REPL. `tests/dap_ui.lua` checks actual
  plugin layouts, focus, keymaps and watch persistence without launching adapters.
- Neotest output rendering is guarded by
  [lua/util/neotest_output_guard.lua](../../lua/util/neotest_output_guard.lua).
  Upstream `output` and `output_panel` read each result output file fully before
  sending it to a terminal buffer, which can freeze Neovim on very large Java
  test output. The local guard caps rendered output to
  `vim.g.neotest_output_max_bytes` or 2 MiB by default, shows the beginning and
  end, and keeps the full temp-file path visible.
  Its synchronous libuv reads use value-first return ordering and close the
  descriptor after a failed read. The compatibility suite exercises both output
  consumers with real large/small files and an injected read failure.
- `neotest-java` file detection is locally overridden at
  [lua/neotest-java/core/file_checker.lua](../../lua/neotest-java/core/file_checker.lua)
  so valid `src/test/java/*Test.java` files are not rejected when the adapter was
  constructed from a stale cwd outside the Java project.
- `neotest-java` root finding is locally overridden at
  [lua/neotest-java/core/root_finder.lua](../../lua/neotest-java/core/root_finder.lua)
  so Java test discovery uses Maven/Gradle roots only and never treats a plain
  `.git` ancestor as a runnable Java project. This avoids `unknown project type:
  unknown` in monorepos or after unrelated cwd changes.
- `neotest-java` result mapping is locally overridden at
  [lua/neotest-java/core/result_builder.lua](../../lua/neotest-java/core/result_builder.lua)
  so a single executed invocation of a parameterized JUnit method maps back to
  the Neotest method node instead of leaving a stale failed summary status.
- `:FormatterInfo` reports active formatter dependencies, including the standalone
  jar, Java executable, and explicit EditorConfig path.
- `:FormatterDaemonStop` or `./stop-formatter-daemons.sh` stops all standalone
  formatter daemons owned by the current user. Later formatting starts one again.
- Directory formatting commands are registered from
  [lua/util/format_dir.lua](../../lua/util/format_dir.lua)
  so [lua/plugins/formatting.lua](../../lua/plugins/formatting.lua)
  stays focused on Conform configuration.
- Format-on-save skips buffers with diagnostic errors from any namespace (LSP or linter) and shows a Conform warning once
  per unchanged error state, so repeated saves do not spam notifications.
- Buffer auto-save writes normal file buffers even when diagnostic errors exist; in
  that case the write proceeds without format-on-save because Conform skips
  formatting on diagnostic errors.
- Format-on-save uses `10000ms` for standalone IntelliJ formatter routes and
  Ruby/RuboCop, and `500ms` for other auto-formatted filetypes.
- Pyright is configured locally through `vim.lsp.config("pyright", ...)` using
  the first executable on PATH, then an absolute Mason fallback, because `mason-lspconfig`
  auto-enable behavior can otherwise bypass repo-local `cmd` customization.
  `:PyrightInfo` shows the exact command the current session will use.
- `<leader>ll` opens `vim.lsp.log.get_filename()` directly instead of calling
  `:LspLog`, because this Neovim runtime does not provide a built-in `:LspLog`
  command.
- Health checks can report unused PHP/Julia/luarocks runtimes or optional
  `mini.icons`; those integrations are not required by this config, which uses
  `nvim-web-devicons`. Check other warnings against the configured workflows.
- Lualine diagnostic and diff symbols intentionally use restrained ASCII labels
  (`E:`, `W:`, `I:`, `H:`, `+`, `~`, `-`) so they remain visible without
  depending on icon fonts or a specific theme.
- Lualine Java status intentionally stays a minimal colored `●` in Java buffers:
  red when the buffer has no attached IntelliJ client or that client is stopped;
  yellow while its initial import is incomplete or its status is busy;
  green when it is attached, ready, and idle. Readiness and busy checks use
  `intellij-lsp.progress.is_ready(client.id)` and
  `intellij-lsp.status.is_idle(client.id)` for that buffer's IntelliJ client.
  Other language clients do not affect the Java indicator.
- `nvim-notify` background is derived from the active float/normal highlights
  via the local `NotifyBackground` refresh hook instead of a TokyoNight-specific
  hex color, so fade animations and popup contrast survive theme switches.
- `venv-selector.nvim` sets `options.override_notify = false` so loading Python
  support preserves Noice's `vim.notify` handler instead of replacing it with
  `nvim-notify` directly.
- Bufferline slant separators are tied to `TabLine` / `TabLineSel` /
  `TabLineFill` highlights rather than ad hoc colors so separators stay readable
  across the installed themes.
- `<leader>bp` routes through the local
  [lua/util/bufferline.lua](../../lua/util/bufferline.lua)
  wrapper instead of raw `:BufferLineTogglePin`. Bufferline can restore stale
  pinned buffer ids from sessions/ShaDa and then crash with `Invalid buffer id`
  while persisting the next pin; the wrapper removes stale ids, persists the
  already-applied pin state, and cleans deleted buffers from bufferline's manual
  groups.
- Detailed Neo-tree cwd behavior is documented in
  [docs/core/neo-tree-cwd-behavior.md](neo-tree-cwd-behavior.md).
- Oil is part of the core editing workflow. In oil buffers, delete/change
  behavior is intentionally restored so `dd` plus `p` works for moving entries.
