# Neovim Session Context

Purpose: one high-signal reference for local behavior that differs from upstream
plugin defaults, repo-specific helpers, and explicit design decisions.

Update this file when:

- a key behavior differs from upstream plugin defaults
- you add repo-specific helper code or workflow glue
- you make a decision that future sessions should preserve

## Start Here

- `<leader>pe` shows the selected Python, loaded project `.env` path, current
  values of its variables, and effective merged PATH.

- Venv picker selection is bound to its originating Python buffer by
  `util.python_venv_picker`. Upstream resolves the alternate/first Python buffer
  while the popup is open, which can save the selection to the wrong project.
  The helper also records the buffer selection when the interpreter is already
  active (upstream otherwise returns before updating buffer memory/cache).

- [docs/core/crash-course.md](/home/konkov/.config/nvim/docs/core/crash-course.md:1): practical usage guide
- [docs/core/plugin-map.md](/home/konkov/.config/nvim/docs/core/plugin-map.md:1): plugin inventory and wiring
- [docs/core/nvim-nav.md](/home/konkov/.config/nvim/docs/core/nvim-nav.md:1): focused navigation cheat sheet
- [docs/core/buffers-windows-tabs.md](/home/konkov/.config/nvim/docs/core/buffers-windows-tabs.md:1): buffer/window/tab mental model
- [docs/git/fix-empty-git-object-lazygit-crash.md](/home/konkov/.config/nvim/docs/git/fix-empty-git-object-lazygit-crash.md:1): LazyGit/Git recovery for empty
  object files
- [docs/python/python-venv-behavior.md](/home/konkov/.config/nvim/docs/python/python-venv-behavior.md:1): Python venv behavior

## Input Model

- Codex has a global `nvim` MCP server running
  `/home/konkov/.local/bin/nvim-mcp` (`nvim-mcp==1.1.1`, installed with
  `uv tool install nvim-mcp==1.1.1`). It discovers native Neovim RPC sockets;
  no Neovim plugin or fixed shared socket is needed. Use `connect` with the
  intended socket when multiple instances are running, then inspect state,
  send mappings/commands, and query diagnostics. Restart Codex if newly
  registered tools are absent. Reinstall with the command above and register
  with `codex mcp add nvim -- /home/konkov/.local/bin/nvim-mcp` on a new host.
  The server exposes editor state rather than pixel screenshots; its
  `send_keys` starts with Escape, so use raw `vim.api.nvim_input` through
  `send_command` when verifying mode-sensitive Insert/Terminal mappings.

- `util.input` wires layout-neutral input adapters to a shared normalizer.
  `util.input.layouts` defines the `keys` / `normalize(char)` interface:
  English returns input unchanged; Russian maps physical ЙЦУКЕН keys to US
  QWERTY. `util.input.normalizer.new(layout)` compiles plain, Shift, Alt, Ctrl,
  and Ctrl+Alt aliases, `langmap`, and raw `getcharstr()` normalization without
  installing mappings or touching plugins. Adapters in `util/input/adapters/`
  own Neovim modes, which-key input, and terminal/LazyGit integration. Actions
  and existing English mappings remain independent of layouts. The default
  normalizer translates Russian input and passes English/unknown keys through;
  it needs no OS layout detection or runtime layout switching.
  `tests/input_normalizer.lua` checks both implementations and another injected
  layout; compatibility and LazyGit checks cover the adapters.

- Standard Russian ЙЦУКЕН keys work as their US QWERTY equivalents for
  Normal/Visual commands and mappings through `langmap`, including shifted
  letters and punctuation. `Space й й` executes `<leader>qq`; `р/о/л/д`
  preserve `h/j/k/l` movement. Inserted text and search/command-line text stay
  Russian. `langremap` is off so mapping output is not translated again.
  `util.input.adapters.which_key` translates which-key's `state.getchar()` result,
  since its popup input loop bypasses native `langmap`.
  The file-change prompt uses the shared normalizer for `O/Щ` (keep the
  buffer), `L/Д` (reload and discard unsaved edits), and `A/Ф` (reload and
  re-detect file options). Enter and Escape keep the buffer. The
  `FileChangedShell` handler leaves automatic reloads under `autoread` and
  passes the selected reload action back to Neovim through `v:fcs_choice`.
  Alt, Ctrl, and Ctrl+Alt combinations have recursive Russian-to-US aliases
  in Normal, Visual/Select, Operator-pending, Insert, Command-line, and Terminal
  modes. For example, `Alt+п` runs `<A-g>` (LazyGit), `Alt+ф` runs `<A-a>`
  (ToggleTerm), and `Alt+с` runs the terminal-local `<A-c>` hide action.
  Aliases resolve the current English mapping, including lazy loaders and
  buffer-local overrides; plain Russian typing stays unchanged. The terminal
  must deliver the modified key to Neovim rather than intercept it itself.
  Normal/Visual/Operator-pending modes also have explicit plain-letter aliases:
  `langmap` alone can execute the translated native command without invoking
  its English mapping (notably `Р/Д` versus Bufferline's `H/L`). Explicit
  Shift events such as `<S-р>/<S-д>` resolve the same mappings. Plain aliases
  stay out of Insert, Command-line, and Select modes to preserve Russian text.
  which-key's modified-key lookup uses raw `getcharstr()` UTF-8 rather than
  feedkeys-escaped bytes; this matters for `<C-р>` / `<S-р>`, since `р`
  contains Neovim's internal K_SPECIAL byte.
  Comment.nvim maps the complete Normal-mode `псс` sequence to `gcc` because
  the shared per-key aliases do not resolve this multi-key mapping.
  marks.nvim forwards `ьъ` and `ьх` as full sequences to `m]` and `m[` so
  they reach next/previous mark before the single-key mark prompt runs.
  mini.ai reads the text-object suffix directly with `getcharstr()`.
  It reserves Russian `ц` for the native word text objects via fallback
  mappings for `iц` and `aц`. This lets mini.surround select the entire word
  with the Russian add-surround sequence `пыфшц`.

- ToggleTerm runs Zsh explicitly, independent of Neovim's default shell.

- Direction model follows standard Vim movement:
  `h = left`, `j = down`, `k = up`, `l = right`
- `<leader>` is space, and the `<Space>` placeholder mapping is defined in
  [lua/config/options.lua](/home/konkov/.config/nvim/lua/config/options.lua:1)
  before plugin setup so `which-key` can install its trigger mapping correctly.
- Which-key declares `<leader>` as an explicit manual trigger and wraps
  `which-key.triggers.suspend()` with a same-mode reattach guard. This prevents
  leader-prefix popups from going dead after a popup timeout/cancel path until
  Neovim is restarted.
- Diffview close also refreshes which-key trigger state through
  [lua/util/which_key_refresh.lua](/home/konkov/.config/nvim/lua/util/which_key_refresh.lua:1).
  This covers the case where Diffview closes windows/tabs and mappings still
  execute but the `<leader>` popup no longer appears. `:WhichKeyRefresh` rebuilds
  the current buffer manually.
- which-key now also seeds the current buffer once after setup, because session
  restore can enter a buffer before which-key's first `BufEnter` attach runs.
  Without that explicit refresh, the live buffer can stay on the plain
  `<Space> -> <Nop>` placeholder and `<leader>` will not pop up which-key until
  the buffer is re-entered.
- `util.which_key_refresh` also schedules active-buffer attachment after
  `which-key.buf.clear()` invalidates triggers (including LSP attach/detach and
  buffer-read events). Upstream's fallback timer checks its last `BufEnter`
  buffer, which can be stale after a `noautocmd` switch, leaving the actual
  current buffer on the leader placeholder indefinitely. Reattachment waits
  until macro recording finishes; `RecordingLeave` schedules it again.
- Node, Perl, Python 3, and Ruby remote-plugin providers are intentionally disabled
  because this config does not use provider-backed remote plugins; this keeps
  `:checkhealth` focused on relevant integrations.
- Clipboard setup is explicit in
  [lua/util/clipboard.lua](/home/konkov/.config/nvim/lua/util/clipboard.lua:1):
  detected tools are stored as absolute commands before `unnamedplus` is enabled,
  and Neovim falls back to plain registers when no system clipboard tool is
  available. This avoids popup/message yank failures from stale or narrowed
  runtime `PATH` values.
- `timeoutlen` is intentionally set to `500` to make leader sequences less
  timing-sensitive with the heavy `<leader>` workflow.
- `smoothscroll` is enabled for smoother wrapped-line scrolling on supported
  Neovim versions.
- Mouse support is disabled by default (`mouse=`) and can be toggled with
  `<leader>um` for temporary GUI/terminal mouse use.
- Plain `j/k` are remapped in [lua/config/keymaps.lua](/home/konkov/.config/nvim/lua/config/keymaps.lua:61).
- Modifier variants are aligned to the same model where practical:
  `<C-j>` lower window, `<C-k>` upper window, `<A-j>` move line/selection down,
  `<A-k>` move line/selection up.
- `[w` and `]w` cycle to the previous/next window. They complement spatial
  window movement on `<C-h/j/k/l>`, while preserving the bracket-prefix pattern
  used by buffer and tab navigation.
- `<leader>ws` equalizes split widths and heights in the current tab, including
  fixed-size sidebars. Their fixed-size settings are restored afterward.
- Telescope is configured so `<C-j>` means next/down and `<C-k>` means
  previous/up in pickers. See [lua/plugins/editor.lua](/home/konkov/.config/nvim/lua/plugins/editor.lua:186).
- Glance is configured consistently: `j` next/down, `k` previous/up. See
  [lua/plugins/glance.lua](/home/konkov/.config/nvim/lua/plugins/glance.lua:48).
- Glance is pinned to the fork branch `javanoo6/glance.nvim` /
  `fix/fs-read-nil-glance-list` because upstream `list.lua` can crash when
  `vim.loop.fs_read()` returns `nil` for bad `file://` locations from some
  LSPs (seen with Helm/YAML).
- Glance `winbar` is intentionally disabled. Its winbar renderer forwards
  decompiled `jdt://...` Java paths through the statusline parser without
  escaping percent-encoded segments, which breaks JDK/decompiled navigation
  with `E539`. See [lua/plugins/glance.lua](/home/konkov/.config/nvim/lua/plugins/glance.lua:104).
- Plugin-local mappings still need explicit overrides when their default
  `j/k` or `<C-j>/<C-k>` behavior diverges from this config's movement model.

## Persistent Preferences

- `javanoo6/persist-toggle.nvim` loads before other eager plugins (priority 10000).
  [lua/util/preferences.lua](/home/konkov/.config/nvim/lua/util/preferences.lua:1)
  owns all 26 registered defaults, their setters, and plugin command bridges.
  [docs/core/preferences.md](/home/konkov/.config/nvim/docs/core/preferences.md:1)
  lists IDs, controls, startup behavior, and scope.
- Saved values live at `stdpath("state") .. "/persist-toggle/state.json"`.
  Existing keymaps persist editing options, diagnostics, hints, reference style,
  Neo-tree reveal, auto-save, autoformat, debug keep-open, Gitsigns display modes,
  Oil hidden files, and Flash search. Session auto-save/restore and automatic
  test-summary opening are also registered preferences.
- Plugin setup consumes or applies saved values rather than overriding them.
  Native `ASToggle`, `TinyInlineDiag enable/disable/toggle`, and the four
  Gitsigns display commands persist the same preferences as their keymaps.
  Auto-session's operational safety disables remain temporary; `<leader>Sa`
  toggles `session_autosave` through persist-toggle and saves the durable preference.
- Editing-option changes apply to normal file windows and future window defaults;
  special plugin buffers keep their own layout settings. Session restore reapplies
  these preferences, preventing saved session local options from winning.
  Markdown/text/gitcommit keep wrap/spell on until an explicit saved override
  exists. Resetting the override restores those filetype defaults.
- `:PersistToggleInfo`, `:PersistToggle {id}`, `:PersistToggleSet {id} true|false`,
  `:PersistToggleReset {id}`, and `:PersistToggleResetAll` manage preferences.
- Temporary windows, watch targets, and buffer-local debugging controls keep
  their existing scope. Themery owns theme persistence; sessions own buffer pins,
  order, and DAP breakpoints.
- Debug-test keys never auto-open the summary and close an existing summary.
  `util.neotest_summary` guards every summary close path: when the summary is
  the tab's last nonfloating window, it first restores an editing split with
  the most recently used listed normal buffer (or a new empty buffer).
  The editing window clears inherited `winfixbuf` so buffer cycling works;
  floating help windows do not count as editing windows.
  Ordinary test runs honor `test_summary_on_run`; `<leader>ts` remains explicit.
  DAP initialization also closes a loaded test summary for other debug entry
  points. `<leader>tl` explicitly uses the integrated strategy so a previous
  debug run cannot silently turn a regular rerun into another debug run.
- `tests/persist_preferences.lua` verifies actual plugin setup and command paths,
  saved false values across two Neovim processes, prose overrides, session restore,
  and resets using disposable state. `tests/neotest_scope.lua` exercises all five
  debug mappings and the DAP listener without launching debuggers.

## Core Editing Deviations

- Astro uses Prettier with `prettier-plugin-astro`, preferring the nearest
  project installation and falling back to `stdpath("data")/astro-formatter`.
  Install the fallback with `npm install --prefix ~/.local/share/nvim/astro-formatter prettier-plugin-astro`.
  CSS, JavaScript, TypeScript, JSX, TSX, and MJS use Prettier; project config applies.
- Agents format explicit code/Markdown paths with `./format.sh FILE...`
  (`--help` for usage). Paths are relative to the caller, so the absolute script
  path also works from other projects. It starts a formatter-only Neovim,
  loads `plugins.formatting` options and Mason's executable PATH, and calls
  `util.format` synchronously without loading sessions, LSPs, or UI plugins.
  Missing/unsupported files or unavailable formatters fail before writes;
  runtime formatter failures exit nonzero and earlier files may already be saved.
- Markdown preview uses `delphinus/md-render.nvim`, loaded on `:MdRender` or
  `<leader>m` actions. `<leader>mt` swaps source/render in the current window;
  `<leader>ms` toggles a vertical source/render split with live updates and
  synchronized navigation. `util.markdown_preview` closes the current document's
  rendered splits in the current tab from either side, including duplicates;
  if the source window was closed, it restores the source first. It uses upstream
  `md_render_state` window variables; check that interface when upgrading.
  `<leader>mp` toggles a floating preview;
  `<leader>md` opens the upstream demo. Render buffers are read-only and the
  source stays editable. Mermaid diagrams render locally through `mmdc` and
  display through Kitty graphics. On Linux, loading the plugin sets
  `PUPPETEER_EXECUTABLE_PATH` to detected system `google-chrome` or `chromium` when no explicit
  override exists: Puppeteer's downloaded Chrome cannot start its sandbox on
  this Ubuntu host, while system Chrome works with the sandbox enabled.
  Experimental insert-mode auto-toggle is not
  enabled, and experimental scaled headings are explicitly disabled.
  `util.markdown_mermaid` implements `<leader>mmw+/-` (20 columns) and
  `<leader>mmh+/-` (20 rows). Global numeric limits `mermaid_width` (78) and
  `mermaid_height` (25) are saved through the preference registry and rebuild
  visible previews immediately; hidden sessions are marked dirty. It scopes
  dimension/sizing hooks to synchronous `preview.build_content`, identifying
  Mermaid cache paths so other images and text keep upstream sizing. Images
  preserve aspect ratio and fit the actual preview window. Check upstream
  `build_content`, `_sessions`, cache paths, and sizing call order on upgrades.
  `util.markdown_images` clears existing image placements on command-line entry
  and suppresses new placements until command-line exit. It then asks the
  renderer to place images again, preserving transmitted image data. This keeps
  delayed image redraws from covering Noice's command palette. The guard wraps
  upstream `setup_images`/`put_image` and reads the pinned renderer's image state;
  check those interfaces when upgrading. It also checks every changed window
  in `v:event` for `WinScrolled`: upstream checks only the first window in
  `<amatch>`, which misses synchronized preview scrolling when the source is
  first. The helper schedules an image repaint for that missed preview, so
  off-screen diagrams are cleared and visible ones move with the text.
  Wrap/smoothscroll settings remain unchanged.
- `$` and `^` are swapped from upstream Vim behavior:
  `$` goes to first non-blank, `^` goes to end of line.
- Plain `j/k` use wrapped display-line movement when no count is given, but
  counted forms use real-line movement. This keeps `5j`, `10k`, etc. sane.
- `<C-s>` saves in insert/normal/visual/select modes.
- `<C-d>` duplicates line or selection instead of default half-page scroll.
  Visual duplication copies whole selected lines in character, line, and block
  modes, using the live anchor/cursor so old selection marks cannot affect it.
- `ga` splits text at and after the cursor onto a line above the remaining
  prefix; `gA` puts it below. The cursor follows the moved text.
- Markdown settings live in `after/ftplugin/markdown.lua` so they run after the
  built-in ftplugin and append its undo script. Wrap/spell settings stay local;
  changing filetype restores defaults. `<CR>` follows heading links outside
  Obsidian vaults by matching their URL fragments against heading slugs.
  Obsidian replaces that fallback on vault-buffer entry.
- Obsidian's personal workspace resolves `~/Obsidian` from the current user's
  home. External links use `vim.ui.open()` for the native platform opener;
  unavailable handlers or launch failures produce a notification.
- Direct `af/if/ac/ic` mappings and text-object navigation belong to
  `nvim-treesitter-textobjects`. mini.ai supplies block/tag/quote/bracket objects
  and next/previous variants (`anf/alf`, `inf/ilf`, and their class equivalents).
  Its function/class specs are retained for those variants.
- Treesitter activation resolves FileType aliases to parser languages, including
  `sh`, JSX, TSX, and `yaml.helm-values`. Markdown/YAML parser languages keep
  stock indentation; missing/unsupported parsers are skipped quietly.
- Both `markdown` and `markdown_inline` are explicit installation targets.
  Inline emphasis, code, and link captures use the latter through Markdown
  injections; startup also requests it when only the block parser is installed.
- `J` is disabled to avoid accidental joins from `<S-j>`.
- `<leader>bd` deletes the current buffer while preserving the current window
  layout. This intentionally avoids raw `:bdelete` behavior, which can collapse
  a split when the deleted buffer is displayed in that window.
- Visual-mode Treesitter selection on `<Tab>` / `<S-Tab>` uses the live visual
  anchor plus cursor position, not `'<` / `'>` marks, because those marks can
  still be unset while a visual mapping is executing.
- Treesitter incremental selection starts from normal mode with `<CR>` or
  `<A-o>`, expands in visual mode with `<CR>`, `<Tab>`, or `<A-o>`, shrinks with
  `<S-Tab>` or `<A-i>`, and moves to the next sibling with `<BS>`.
- `[<Tab>` and `]<Tab>` switch to the previous and next tab respectively. This
  leaves the existing bracket-prefix mappings such as `[b` and `]b` intact.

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
  [lua/util/session_scrub.lua](/home/konkov/.config/nvim/lua/util/session_scrub.lua:1)
  cleans only the exact managed file: `SourcePre` supplies the restore path,
  and `v:this_session` supplies the path after `:mksession`. The source hook is
  installed before auto-session setup so it also covers startup restoration.
  Old sessions are repaired when next restored; there is no eager migration or
  repeated directory scan. Clean files are read but not rewritten. Files outside
  auto-session's configured root are excluded. The installed restore hook passes
  a display name, so the source event avoids guessing escaped/branch filenames.
  [tests/session_scrub.lua](/home/konkov/.config/nvim/tests/session_scrub.lua:1)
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
  [docs/core/root-detection-policy.md](/home/konkov/.config/nvim/docs/core/root-detection-policy.md:1).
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
  [lua/util/ruby.lua](/home/konkov/.config/nvim/lua/util/ruby.lua:1).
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
  [lua/plugins/completion.lua](/home/konkov/.config/nvim/lua/plugins/completion.lua:38)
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
  or launching LSPs. Selene uses the repo-local [vim.yml](/home/konkov/.config/nvim/vim.yml:1)
  standard library so the Neovim `vim` global is accepted.
- Optional interactive regressions live in
  [tests/e2e/README.md](/home/konkov/.config/nvim/tests/e2e/README.md:1).
  The Python runner uses dedicated MCP servers and disposable PTY editors,
  preserves evidence, and disables automatic plugin/tool installation. It is
  separate from `make check`; language cases launch real servers and tests.
  The `layout` suite preserves confirmed Russian-input anomalies as failing
  parity assertions until those defects are resolved.
- [docs/core/compatibility-patches.md](/home/konkov/.config/nvim/docs/core/compatibility-patches.md:1)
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
  [lua/util/neotest_failed.lua](/home/konkov/.config/nvim/lua/util/neotest_failed.lua:1).
  `<leader>tF` reruns currently failed test positions from Neotest's cached
  results, limited to the active test scope/project root.
- `nvim-dap-ui` is the shared debugger UI for Java, Go, Python, and other DAP
  adapters. [lua/util/debug_ui.lua](/home/konkov/.config/nvim/lua/util/debug_ui.lua:1)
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
  [lua/util/neotest_output_guard.lua](/home/konkov/.config/nvim/lua/util/neotest_output_guard.lua:1).
  Upstream `output` and `output_panel` read each result output file fully before
  sending it to a terminal buffer, which can freeze Neovim on very large Java
  test output. The local guard caps rendered output to
  `vim.g.neotest_output_max_bytes` or 2 MiB by default, shows the beginning and
  end, and keeps the full temp-file path visible.
  Its synchronous libuv reads use value-first return ordering and close the
  descriptor after a failed read. The compatibility suite exercises both output
  consumers with real large/small files and an injected read failure.
- `neotest-java` file detection is locally overridden at
  [lua/neotest-java/core/file_checker.lua](/home/konkov/.config/nvim/lua/neotest-java/core/file_checker.lua:1)
  so valid `src/test/java/*Test.java` files are not rejected when the adapter was
  constructed from a stale cwd outside the Java project.
- `neotest-java` root finding is locally overridden at
  [lua/neotest-java/core/root_finder.lua](/home/konkov/.config/nvim/lua/neotest-java/core/root_finder.lua:1)
  so Java test discovery uses Maven/Gradle roots only and never treats a plain
  `.git` ancestor as a runnable Java project. This avoids `unknown project type:
  unknown` in monorepos or after unrelated cwd changes.
- `neotest-java` result mapping is locally overridden at
  [lua/neotest-java/core/result_builder.lua](/home/konkov/.config/nvim/lua/neotest-java/core/result_builder.lua:1)
  so a single executed invocation of a parameterized JUnit method maps back to
  the Neotest method node instead of leaving a stale failed summary status.
- `:FormatterInfo` reports active formatter dependencies, including the standalone
  jar, Java executable, and explicit EditorConfig path.
- `:FormatterDaemonStop` or `./stop-formatter-daemons.sh` stops all standalone
  formatter daemons owned by the current user. Later formatting starts one again.
- Directory formatting commands are registered from
  [lua/util/format_dir.lua](/home/konkov/.config/nvim/lua/util/format_dir.lua:1)
  so [lua/plugins/formatting.lua](/home/konkov/.config/nvim/lua/plugins/formatting.lua:1)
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
  [lua/util/bufferline.lua](/home/konkov/.config/nvim/lua/util/bufferline.lua:1)
  wrapper instead of raw `:BufferLineTogglePin`. Bufferline can restore stale
  pinned buffer ids from sessions/ShaDa and then crash with `Invalid buffer id`
  while persisting the next pin; the wrapper removes stale ids, persists the
  already-applied pin state, and cleans deleted buffers from bufferline's manual
  groups.
- Detailed Neo-tree cwd behavior is documented in
  [docs/core/neo-tree-cwd-behavior.md](/home/konkov/.config/nvim/docs/core/neo-tree-cwd-behavior.md:1).
- Oil is part of the core editing workflow. In oil buffers, delete/change
  behavior is intentionally restored so `dd` plus `p` works for moving entries.

## Java Stack: Local Solutions

- IntelliJ LSP owns Java; obsolete `nvim-java` / JDTLS runtime helpers and
  plugin spec have been removed. `spring-boot.nvim` is not configured.
  Neotest uses `util.neotest_intellij` with
  neotest-java's discovery/XML result readers; no JDTLS execution path or backend selector.
- Plugin revision: `77dc3e118a381e59f0d0b3e368e4b3a088280ab7`; server bundle:
  `263.7084.0`, updated on 2026-10-30 after the previous EAP bundle
  `263.6379.0` expired. The new bundle has a different agreement, so acceptance
  of the old EAP agreement (2026-10-10) is no longer forced in config. Upstream
  asks for region, agreement acceptance, and data-sharing preferences and stores
  the answers. `:IntellijLspLicense setup` repeats setup; `:IntellijLspLicense`
  handles activation. The new server reported `StartedUnlicensed` at upgrade;
  no license or trial was activated by the update.
- IntelliJ server JVM options are explicit in `lua/plugins/intellij-lsp.lua`:
  128 MiB initial heap, 1 GiB maximum heap, 512 MiB reserved code cache, G1 GC,
  and the user's diagnostic/system-property options. Crash logs and heap dumps
  resolve to `~/java_error_in_idea_%p.log` and `~/java_error_in_idea.hprof`;
  Lua expands the home directory because JVM arguments do not pass through a
  shell. The plugin supplies these options through `IJ_JAVA_OPTIONS`.
- `gt` opens IntelliJ type hierarchy (subtypes) in attached Java buffers. It is
  buffer-local; other filetypes keep Vim's next-tab behavior.
- Current Java workflows and their limitations are documented in
  [docs/java/java-workflow.md](/home/konkov/.config/nvim/docs/java/java-workflow.md:1).
- `lua/util/java_intellij.lua` wraps the pinned plugin's client factory to merge
  cmp/file-operation capabilities and disable built-in completion after attach.
  The wrapper forwards settled consent as the factory's third argument, and
  an unset `accept_eula` delegates to upstream consent setup. `JavaInfo` reads
  actual stored consent rather than only the config's acceptance flag.
  Upstream `autotrigger=false` alone still enables built-in completion.
- IntelliJ root detection and local workspace attachment skip virtual/non-file
  buffers. Diffview revision and index buffers can still have `filetype=java`
  (and index buffers can have empty `buftype`); searching their `diffview://`
  names previously found cwd's `pom.xml` as root `.` and failed initialization
  on `file://.` while cycling files after `<leader>GM`. Real Java files keep
  normal attachment; upstream retains ownership of decompiled library buffers.
- Java inlay hints override upstream `hints.collapse complex types` to `false`
  through `inlay_hint_settings.jetbrains.java` in `lua/plugins/intellij-lsp.lua`,
  so generic type arguments remain visible (for example, `Map<String, String>`
  instead of `Map<...>`). Hint enablement stays with the repo's `<leader>uh` control.
- Plugin theme, Git, leader keymaps, completion triggers/Enter, signature popup,
  folds, upstream run/debug defaults, and independent format-on-save are disabled
  to preserve repo ownership of those workflows.
- IntelliJ file templates are enabled for new empty Java files: Class, Interface,
  Record, Enum, Annotation, and Exception. The picker derives the package and name
  from the project path; `:IntellijLspFileTemplate` opens it manually for an empty
  attached buffer. Selecting a template creates the file on disk before interpolation.
- Neo-tree `a` -> `SomeClass.java` -> `o` offers that picker after the new empty
  Java buffer has an IntelliJ client. `lua/util/java_file_templates.lua` tracks
  Neo-tree's `file_added` paths and handles buffer entry/late LSP attachment,
  because on-disk creation bypasses upstream's `BufNewFile` template trigger.
  Populated files are ignored; cancellation/reopening does not repeat the picker.
- `:JavaInfo` reports the IntelliJ client/root, JDK, bundle and EULA state.
- `<leader>jr/jd/jc/jl` run/debug/stop/toggle output through
  [lua/util/java_launch.lua](/home/konkov/.config/nvim/lua/util/java_launch.lua:1).
  Launch resolution and adapter startup use the source workspace's client ID;
  no upstream first-global-client selection. Source is saved before building;
  Maven/Gradle builds stream into IntelliJ output and failures block launch.
  Remote attach is unavailable.
- Java tests use IntelliJ's test compile command, JDK, and classpath with JUnit
  Console execution and XML results. Existing nearest/file/package/debug,
  failed-rerun, and sequential mappings remain. Parameterized invocations aggregate
  into their method node. JPMS, overloaded test methods, and nonstandard source
  layouts remain limitations of this bridge. Run `:NeotestJava setup` if the console
  jar is missing; it does not install or start JDTLS.
- `<leader>ci/cI` use freshly pulled IntelliJ diagnostic `Import class` fixes;
  ambiguity uses the plugin picker. Bulk imports wait for edits between fixes and
  pause after a cancelled/unanswered picker. Field-usage counters and JDTLS lens glue
  are absent; references use the normal LSP navigation keys.
  References remain on `gR` (Glance).
  The pinned IntelliJ plugin exposes Run/Debug code lenses, not a field-usage
  counter setting. Inspection of server bundle `263.6379.0` found JVM main-entry
  lens providers and no dedicated field-count lens provider; IDE Code Vision
  classes bundled with the server do not establish an exposed LSP feature.
- `JavaRestart` restarts only the owning workspace; `JavaCleanCorruptWorkspaces`
  and `<leader>XC/XJ` clear only its reported index inside its claimed cache slot.
  Restart allows a short graceful stop then forces it if necessary, waits for
  actual exit, and checks ownership before deletion. Other workspaces remain active.
- `JavaBranchRefresh` explicitly reloads the owning workspace. BufEnter/FocusGained
  detect HEAD changes and reload; BufEnter/SessionLoadPost/LspAttach ensure a loaded
  Java buffer reattaches without a duplicate client. Scratch storage remains
  project-local, preferring test sources; dependency completion and run/debug are
  checked. `spring-boot.nvim` relies on unsupported `sts.java.*` commands and stays off.
- `JavaProjectUpdate` / `<leader>ju` reloads only the workspace owning the current
  buffer, including build-file buffers. Mixed Maven/Gradle roots explicitly use
  Maven on initial import and reload; other roots keep auto-detection.
- IntelliJ follow-up suggestion commands target nvim-cmp, and follow-up rename
  targets the IntelliJ client. LSP completion snippets use LuaSnip; upstream
  SnippetTextEdit live templates use Neovim's native snippet engine.
- Pinned server `263.6379.0` inspection diagnostics have fixed selection limits:
  unused declarations are explicitly disabled, several requested checks are off
  or informational, and a live project-profile override did not affect results.
  Imports/raw types/unchecked calls/self-assignment/constant conditions and
  accidental boolean assignments do report warnings. See `docs/java/java-workflow.md` for diagnostic limits; Lua display settings
  cannot enable checks the server does not emit.
- `JavaInfo` includes progress state and whether initial import finished.
- Conform uses the standalone `intellij-code-formatter` 0.0.7 jar (submodule
  `232b3b9`) for Java, Markdown, HTML/XHTML, XML/XSLT, Python (`.py`/`.pyw`/`.pyi`),
  JSON/JSONC/JSON5, TOML, YAML (`.yaml`/`.yml`, including Helm values), and
  Bash/Zsh. `util.format.standalone_filetypes` owns the routes, availability
  checks, disabled LSP fallback, and the 10-second format-on-save timeout.
  Full-file Java formatting optimizes imports and rearranges members;
  range requests omit both cleanup flags and use Conform's filtered formatting
  edits. The jar is more capable than pinned LSP formatting for these routes;
  the comparison table is in `lua/plugins/formatting.lua`.
- [lua/util/format.lua](/home/konkov/.config/nvim/lua/util/format.lua:1) checks
  Java/jar availability and disables LSP fallback on standalone routes.
  Formatting does not wait for the IntelliJ language server or project import.
  The explicit style file is this config's `.editorconfig`, restoring the previous
  standalone formatter policy.
- JSON now uses the jar too; Prettier remains for JavaScript/TypeScript.
  Shell formatting uses bundled shfmt; Python formatting requires no interpreter,
  but Python import sorting/removal remain unsupported. Helm templates keep
  their distinct `helm` filetype; only plain YAML values use the YAML formatter.
- Conform LSP requests run inside `nvim_buf_call` for their target because this
  Conform revision builds formatting parameters from the current buffer's URI
  and indentation even when `bufnr` is supplied. Directory writes temporarily
  disable autoformat to avoid duplicate cleanup.
- `:JavaInitProject [dir]` / `<leader>ji` creates a Java 21 Maven or Gradle
  project, opens `Main.java`, and changes cwd to its root. Java scratch files
  remain project-local, preferring test sources; `:ScratchInfo` reports the path.
- Neotest scope, discovery filtering, package/file target resolution, and the
  guarded current-file discovery fallback live in
  [lua/util/neotest_scope.lua](/home/konkov/.config/nvim/lua/util/neotest_scope.lua:1).
- Activating a Neotest scope never changes global/tab/window cwd or the
  remembered explorer scope. Test targets and process working directories are
  independent of the editor workspace; opening summary or running tests from
  another project does not redirect Neo-tree, Telescope, or session cwd.
- Discovery retains the union of explicitly activated test scopes for the
  session, so activating another project/module does not exclude an earlier
  asynchronous discovery pass. Ignored directories and unactivated siblings
  remain excluded. `SessionLoadPost` clears those remembered scopes.
- Discovery filtering uses Neotest's root-relative directory path as supplied
  (it already includes the directory name). Before any scope is activated, the
  current-buffer fallback yields out of libuv fast callbacks before reading
  buffer APIs, avoiding `E5560` during cold/session-restored discovery.
- Go test-file detection uses the most specific activated scope for its
  GOPATH/GOROOT check, falling back to editor cwd for unactivated paths. This
  keeps an activated GOPATH project discoverable after switching projects,
  while retaining the adapter's guard against unrelated SDK/dependency tests.
- `util.neotest_python` wraps the adapter's public `build_spec` method to capture
  the owning project root and assign both RunSpec and DAP cwd. Unmarked files
  use their directory; an explicit run `cwd` override is honored. A builder
  finishing after another scope activates still launches from its source root.
  Go and IntelliJ Java builders already set their process working directories.
- Neotest run wrappers capture the source buffer/path before opening Neotest UI
  windows, then resolve file/package targets from that captured path. This keeps
  `<leader>tt`, `<leader>tf`, `<leader>tp`, and `<leader>tP` aimed at the test
  file that had focus when the key was pressed, even when split/UI window changes
  leave another buffer visible or current.
- `<leader>tr` and `<leader>td` also capture the source cursor before changing
  Neotest UI (regular runs may open the summary; debug runs close it). They
  resolve the nearest test from that original
  buffer/line instead of relying on Neotest's no-argument `run.run()`, because
  the summary split becomes current before the run starts.
- The Neotest summary window uses the repo-local opener in
  [lua/util/neotest_summary.lua](/home/konkov/.config/nvim/lua/util/neotest_summary.lua:1):
  it opens as a right-side vertical split sized to one third of the screen by
  default, or one quarter when the current tab already has two or more vertical
  file-buffer columns.
- `<leader>tt` for Java starts one `neotest-java` JUnit Console command for the
  current file/class target, not one Neovim-spawned process per test method.
  Method execution order is controlled by JUnit/project settings, but Neotest
  summary results are populated only after `neotest-java` reads the completed
  JUnit XML reports, so `<leader>ts` may update at class/file completion rather
  than after each method.
- `<leader>tq` uses [lua/util/neotest_sequential.lua](/home/konkov/.config/nvim/lua/util/neotest_sequential.lua:1)
  to collect discovered `test` nodes under the current file and run them one by
  one. It is generic Neotest plumbing, but Java is the main supported use case;
  adapters must support running individual test-node IDs for it to behave well.
- `<leader>tu` repeats the nearest test until failure; `<leader>tn` prompts for
  a maximum number of attempts for the nearest test, stopping early on failure.
  Both share `<leader>tr` discovery through `util.neotest_scope.resolve_nearest`
  and capture the file/cursor before opening any UI. The custom Neotest
  consumer `util.neotest_repeat` receives the client through consumer setup,
  waits for each run, and checks its results before starting another. Repeats
  force integrated execution and disable concurrency; missing results, runner
  errors, and all-skipped runs stop the loop. `<leader>tS` cancels an active loop
  and stops its target, otherwise retaining the interactive stop picker.

## C and C++ Toolchains

- Treesitter covers C, C++, and CMake. clangd provides completion, diagnostics,
  navigation, rename, and clang-tidy diagnostics. Use
  `:LspClangdSwitchSourceHeader` to switch between an implementation and its
  header. `<leader>cf` and format-on-save use clang-format and the nearest
  `.clang-format`. Mason supplies the host clangd on supported platforms and can
  install clang-format when it is missing from PATH. Linux ARM64 uses an existing
  clangd or installs `conda:clang-tools@23.1.6` with mise because Mason lacks an
  ARM64 build. The user-local install is added to Neovim's PATH; `:ClangdInstall`
  retries failures. Arch Linux ARM also provides clangd in the `clang` package.
- `<leader>ct` or `:CppToolchain` chooses host or Docker tooling for the
  current project. The picker can change the local Docker image, project
  mount, build/compile database directory, and both LLVM executable names.
  It saves the selection in Neovim state by project root and restarts that
  project's clangd. `:CppToolchainInfo` shows the selected command and database
  path. Docker images must be available locally and include the selected
  executables. Navigation within the project is mapped back to the checkout.
  External headers may be readable only inside the container.
- Host tools are the default for every workspace. Generate
  `compile_commands.json` with the project's build workflow, then select
  its directory in the picker. For CMake, that usually means configuring
  with `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`. Docker compilation databases
  should use the paths that clangd sees inside the container. If the
  database was missing when clangd started, restart clangd after generating it.

### CloudFS picker example

- Choose **Configure Docker toolchain**. For builder version `0.2.10`,
  enter image `cloudfs-nvim:0.2.10`, container path `/cloudfs`, database
  directory `ci/build`, and executables `clangd-19` and `clang-format-19`.
  CloudFS uses C++17 and enforces clang-format 19 with its `.clang-format`.
- CloudFS generates the database with `./ci/build.sh -c`. It runs and
  debugs tests with `./ci/run_tests.sh` and `./ci/run_tests.sh -d`. The
  scripts manage their own builder, and tests require the deployed minikube
  stack and `/dev/fuse`.
- The CloudFS builder includes clang-format 19. Add clangd 19 in a
  companion image. For builder version 0.2.10 on this host, use the
  following recipe. Update the base reference and tag when the builder
  version changes. The clangd config accounts for a Boost 1.74 header
  that Clang 19 rejects under its enum constexpr conversion diagnostic.

  ```sh
  docker build -t cloudfs-nvim:0.2.10 - <<'EOF'
  FROM 192.168.49.250:5000/cloudfs-builder:0.2.10
  RUN sed -i 's|http://mirror.qboard.tech/repository/debian|https://deb.debian.org/debian|g' /etc/apt/sources.list.d/debian.sources \
      && apt-get update \
      && apt-get install -y --no-install-recommends clangd-19 \
      && rm -rf /var/lib/apt/lists/*
  ENV XDG_CONFIG_HOME=/etc/cloudfs-editor
  RUN mkdir -p "$XDG_CONFIG_HOME/clangd" \
      && printf '%s\n' 'If:' '  PathMatch: /cloudfs/.*' 'CompileFlags:' \
      '  Add: [-Wno-enum-constexpr-conversion]' > "$XDG_CONFIG_HOME/clangd/config.yaml"
  EOF
  ```

## LSP / UI Decisions

- LSP “go to” flows prefer Glance over raw jumps for defs/refs/types/impls.
- `<leader>co` opens Aerial as an explicit left-side code outline. It is
  intentionally not auto-opened and closes after jumping to a symbol, so it acts
  like a temporary outline picker rather than a persistent sidebar.
- Glance and Neo-tree preview scrolling both use plugin-local `<C-u>` /
  `<C-d>` for up/down. This differs from normal-buffer `<C-d>`, which
  duplicates lines here.
- Code actions use `actions-preview.nvim` for richer UI and diff-backed actions.
  If `actions-preview.nvim` or its Telescope-backed setup fails,
  `<leader>ca`/`<A-CR>` fall back to native `vim.lsp.buf.code_action()`.
- Java extract-to-local-variable may move focus into the follow-up rename prompt.
  Use `<C-w>w` to cycle focus back to the hover/floating window, or `<C-w>p` to
  return to the previously focused window.
- LSP rename uses [lua/util/lsp_rename.lua](/home/konkov/.config/nvim/lua/util/lsp_rename.lua:1)
  to wrap each attached client's rename handler once. Successful non-nil results
  refresh loaded inlay-hint buffers after the existing handler applies edits.
  Custom client handlers are preserved; otherwise the wrapper delegates to the
  current global handler. No global replacement or restoration timer is used.
  `<leader>cr` retains native prompts/prepare-rename and selects only IntelliJ
  for Java. IntelliJ follow-up renames also use the installed client wrapper.
  `tests/lsp_rename.lua` checks cancellation, errors, overlapping requests,
  custom handlers, and Java routing through the native API. A real IntelliJ
  smoke test in a disposable Maven project updated a method declaration and
  call site, refreshed hints, and preserved the global handler. Interactive
  typing and complex refactoring conflicts were not exercised by that probe.
- Inline diagnostics are provided by `tiny-inline-diagnostic.nvim`, restored from
  `persist-toggle` after setup on LSP attach, and toggled with `<leader>ud`.
  The former immediate and scheduled unconditional enables were removed.
- LSP inlay hints are managed by
  [lua/util/inlay_hints.lua](/home/konkov/.config/nvim/lua/util/inlay_hints.lua:1)
  through Neovim's native `vim.lsp.inlay_hint` API and toggled with
  `<leader>uh`. Switching between normal and insert mode does not toggle hints;
  Go and Python clear stale hint text after edits. Java relies on native LSP hint
  updates without the custom clear-on-edit hook.
- Noice is allowed to own command/message UI, but hover/signature rendering is
  intentionally disabled there to avoid conflicts with the chosen editing setup.
  Inlay-hint error suppression was removed so both invalid-column errors and
  other inlay-hint notifications remain visible through normal Noice routes.
  This is an observation decision, not a claim that the original error is fixed.
- `<C-CR>` and `<leader>Hy` open Yanky's Telescope `yank_history` picker through
  [lua/util/yank_history.lua](/home/konkov/.config/nvim/lua/util/yank_history.lua:1).
  In the picker's Normal mode, `y` copies the selected entry to the default
  register and closes without pasting, matching upstream `r` / Insert `<C-r>`.
  Insert-mode `y` remains search input.
  Insert `<C-x>` and Normal `d` use the local deletion action, which updates
  every remaining entry's storage index after each removal. This fixes upstream
  Yanky's stale indexes during repeated or multi-selection deletion, including
  entries hidden by a search. `Esc` closes the picker; use `<C-\><C-n>` to enter
  Normal mode. The deletion action assumes history is not externally changed
  while the picker is open.
- `<C-A-CR>` opens Yanky's built-in ring-history picker. Dressing has a
  prompt-specific override for `Ring history>` so this picker uses a larger
  no-preview horizontal Telescope window (`80%` width, `70%` height) without
  changing other select prompts.
- LSP hover and signature-help floats use rounded borders through explicit
  `vim.lsp.handlers` configuration; `vim.lsp.util.open_floating_preview` is not
  monkey-patched globally.
- Reference highlighting style is managed locally in `util/init.lua`, not left to
  plugin defaults.
- UI/highlight conflict inspection is centralized in
  [lua/util/ui_debug.lua](/home/konkov/.config/nvim/lua/util/ui_debug.lua:1).
  Use `:UiInspect` or `<leader>ui` to open a cursor-position report covering
  `vim.inspect_pos()`, Treesitter captures, parser state, diagnostics, conceal,
  and the current colorscheme.
- Buffer-local noisy-layer toggles are available as `:UiToggleTreesitter`
  (`<leader>uT`) and `:UiToggleIlluminate` (`<leader>uI`).
- Treesitter highlighting remains enabled for Markdown and YAML, but Treesitter
  indentation is not forced for those filetypes because it is more likely to
  fight prose/list indentation and YAML alignment.
- Manual Treesitter startup is guarded with `pcall`; if a parser is broken or
  missing, editing continues and a per-filetype warning is shown instead of
  raising from the `FileType` autocmd.
- Treesitter incremental selection mappings call Neovim's built-in
  `vim.treesitter._select` module directly.
- DAP virtual text masks values when the variable name or rendered value
  contains common secret terms: `secret`, `api_key`, `apikey`, `token`,
  `password`, `passwd`, `credential`, or `authorization`.
- The shared DAP UI opens on stops and closes on exit by default.
  `<leader>dU` keeps the panel open, but upstream clears terminated-frame values.

## Git / Merge Decisions

- Diffview is the primary repo/file history and merge-view tool.
- LazyGit is customized via both user config and repo-local
  [lazygit/config.yml](/home/konkov/.config/nvim/lazygit/config.yml:1).
- LazyGit opens from `<leader>Gg` or the direct alternate shortcut `<A-g>`.
- `:LazyGit` and both shortcuts select the current file in Files when Git
  reports a change on disk. `util.lazygit_focus` opens the file's worktree,
  waits for the Files panel, and searches for the repo-relative path in the flat
  list before restoring the tree view and scrolling the selected row into view.
  Clean buffers use the regular opener. This uses the default English UI labels,
  list footer, and search/tree/navigation bindings in LazyGit 0.58 and 0.66.
  The helper recognizes both `Search:` and `Filter:` prompts, and closes its
  own prompt if selection times out. Startup dialogs, early input, and ambiguous
  searches can skip selection.
- In LazyGit's stash panel, `Space` applies and `g` pops via
  [scripts/lazygit-unstash.sh](/home/konkov/.config/nvim/scripts/lazygit-unstash.sh:1).
  Successful restores leave restored changes unstaged, including new files;
  the helper saves the pre-apply index tree and restores it without touching
  working files, preserving pre-existing staged content. A failed apply keeps
  Git's conflict/index state and retains the stash. Pop drops the selected stash
  only after apply and index restoration succeed. Russian `п` uses the same
  pop action through the existing terminal layout aliases.
  `tests/lazygit_unstash.lua` checks apply/pop, older stash selection, restored
  additions/edits/deletions, pre-existing staging/working edits, and conflicts.
- `util.input.adapters.lazygit` uses the shared terminal adapter to add
  buffer-local Russian ЙЦУКЕН command aliases
  inside LazyGit's terminal, including uppercase letters and punctuation.
  `о/л` move down/up and `й` quits. Ordinary terminals keep plain Russian input.
  LazyGit's cursor-show/hide output selects text entry versus command input,
  preserving Russian commit messages and search/filter text automatically.
  This follows LazyGit 0.58's editable-view cursor behavior; recheck it after
  upgrades. The helper wraps `vim.fn.jobstart` only for terminal argv launches
  whose executable is `lazygit`, preserving the original stdout callback.
  `b:lazygit_russian_text_input` exposes the detected state for inspection.
- LazyGit uses an explicit dark selected-line background in the repo-local
  config so green diff text remains readable while staging hunks from the TUI.
- LazyGit's float uses scaling factor `0.9` with a rounded border.
- Inside LazyGit, `<A-m>` (`<A-ь>` on Russian layout) closes LazyGit and opens
  Diffview in a full tab in the same Neovim, using the current window's cwd.
  During a merge/rebase, select a conflicted file in Diffview for its merge view.
  This route does not invoke `git mergetool` or start another editor; save the
  result, close Diffview with `<leader>Gq`, and reopen LazyGit to stage/continue.
  LazyGit's external mergetool action still uses the configured nested editor.
- LazyGit's left panel column uses 25% of the width (`gui.sidePanelWidth`),
  leaving 75% for the main diff instead of the upstream one-third/two-thirds split.
- LazyGit's `o` open-file action is overridden through `os.open` in the
  repo-local config. It runs
  [scripts/lazygit-open-in-nvim.sh](/home/konkov/.config/nvim/scripts/lazygit-open-in-nvim.sh:1),
  which closes the LazyGit float through
  [lua/util/lazygit_open.lua](/home/konkov/.config/nvim/lua/util/lazygit_open.lua:1)
  and opens the selected file with `:edit` through the current Neovim `$NVIM`
  server in the same tab/window context instead of a new tab.
  This avoids Linux `xdg-open` / GNOME text editor for changed files while
  preserving `e` as LazyGit's editor action.
  [lua/util/lazygit_config.lua](/home/konkov/.config/nvim/lua/util/lazygit_config.lua:1)
  exports `NVIM_LAZYGIT_OPEN_HELPER` from `stdpath("config")` before launching
  LazyGit, so the shell helper follows custom config paths on Linux/macOS.
  The YAML command quotes that helper path and leaves `{{filename}}` unwrapped:
  LazyGit already shell-quotes filenames. Outside this integration, the helper
  path falls back to `${XDG_CONFIG_HOME:-$HOME/.config}/${NVIM_APPNAME:-nvim}`.
  Global LazyGit config is discovered with `lazygit --print-config-dir` and
  included only when present; repo overrides remain last. That preserves native
  Linux/macOS/XDG/legacy directory selection instead of guessing the OS path.
  `tests/portability.lua` checks simulated Linux/macOS paths and URL handlers,
  missing vault/openers/configs, and real shell-helper RPC with spaces/quotes in
  filenames. It does not launch a browser, modify a vault, or run macOS itself.
- Inside LazyGit's terminal buffer, `<A-a>` first sends LazyGit `q` and then
  opens ToggleTerm after LazyGit exits. This prevents stacking the terminal
  float over the LazyGit float.
- Git mergetool finish/abort keys are installed for both classic diff-mode
  Neovim and LazyGit's nested `nvim "$MERGED" -c "DiffviewOpen"` flow:
  `<leader>GQ` writes all/quits back to LazyGit, and `<leader>GA` aborts.
- LazyGit's terminal passes `<C-h/j/k/l>` through to LazyGit and nested merge
  editors. Global terminal window-navigation mappings otherwise consume these
  keys in the outer Neovim and move focus behind the LazyGit float. Modified
  Russian aliases resolve the same buffer-local mappings.
- `git-conflict.nvim` is installed for inline marker resolution in ordinary
  files, including accidentally committed conflict markers. `:GitConflictMarkers`
  and `<leader>GC` search tracked files for committed marker lines and open the
  results in quickfix. The scanner reads working-tree contents of tracked files
  and matches each marker prefix with a separate Lua pattern (Lua patterns do
  not support regex `|` alternation). Git's NUL-delimited tracked-file list is
  read with `vim.system` to preserve filename boundaries. Markdown fenced
  examples are skipped.
  After jumping, `<leader>GC` opens a marker-derived three-pane merge tab:
  read-only ours/theirs above, the original editable buffer below.
  `<leader>Cm` / `:GitConflictMerge` opens this view directly.
  `<leader>Gq` closes it and keeps unsaved source edits in the original tab.
  References are snapshots of the marker sides, not historical Git stages;
  choices use the existing `<leader>Co/Ct/Cb/C0` mappings in the result pane.
  `:GitConflictMarkers!` remains quickfix-only.
- `git-conflict.nvim` diagnostic suppression is handled in
  [lua/plugins/git.lua](/home/konkov/.config/nvim/lua/plugins/git.lua:1) with
  `vim.diagnostic.enable(false, { bufnr = ... })`, because plugin release 2.1.0
  still calls the removed `vim.diagnostic.disable()` API on Neovim 0.12.
- Gitsigns hunk commands are intentionally buffer-local and grouped under
  `<leader>Gh*`.
- `]H` / `[H` navigate next/previous staged hunks in the current buffer using
  Gitsigns' `target = "staged"`; `]h` / `[h` keep their existing unstaged navigation.
  Explicit buffer-local `ъР` / `хР` aliases forward to the English staged-hunk
  mappings so direct Russian input works as well as which-key's translated input.
- Gitsigns uses visible but quiet delete/topdelete signs instead of empty delete
  markers, so removed-line context is visible in the sign column.
- Live git hunks view is repo-local glue in
  [lua/util/live_hunks.lua](/home/konkov/.config/nvim/lua/util/live_hunks.lua:1).
  `<leader>ug` / `:LiveHunksToggle` opens a right-side scratch buffer for the
  current file's unstaged hunks, taking half the screen width when opened.
  Gitsigns `get_hunks()` is its only data source;
  there is no separate Git process or diff parser. A nil result means Gitsigns
  is not attached, while an empty table means no unstaged hunks. The panel shows
  that distinction and refreshes on `GitSignsUpdate`, including after delayed
  attachment. It keeps one scratch row per source line so `WinScrolled` can
  sync the view topline with the edit window.
  `tests/live_hunks.lua` verifies real Gitsigns attachment, clean/unsaved hunks,
  rapid edits, source selection, scroll synchronization, unavailable/error
  states, and closing the panel with a refresh pending. Direct synchronous Git
  calls from the panel are prohibited in that probe.
- Diffview branch/ref helpers use structured `vim.cmd.DiffviewOpen(...)` calls
  for dynamic ref arguments.
- Planned work:
  [docs/plans/code-action-cleanup-highlight-plan.md](/home/konkov/.config/nvim/docs/plans/code-action-cleanup-highlight-plan.md:1)
  tracks unimplemented code-action cleanup highlighting. Toggle persistence is
  implemented through `persist-toggle.nvim`; the old local-helper proposal in
  [docs/plans/persist-toggle-state-task.md](/home/konkov/.config/nvim/docs/plans/persist-toggle-state-task.md:1)
  is superseded.

## External Workflow Helpers

- LeetCode DSA roadmap selection/query logic lives in
  [lua/util/leetcode_roadmap.lua](/home/konkov/.config/nvim/lua/util/leetcode_roadmap.lua:1);
  [lua/plugins/leetcode.lua](/home/konkov/.config/nvim/lua/plugins/leetcode.lua:1)
  only handles plugin setup, cookie refresh, and keymaps.
- `:LeetCookies` refreshes the plugin's owner-only cache from the Firefox
  cookies for `leetcode.com`. An existing `lua/private.lua` can seed a
  missing cache. Refresh leaves that file intact.

## Deep-Dive Docs

- Navigation and usage:
  [docs/core/crash-course.md](/home/konkov/.config/nvim/docs/core/crash-course.md:1)
  [docs/core/nvim-nav.md](/home/konkov/.config/nvim/docs/core/nvim-nav.md:1)
  [docs/core/notation-reference.md](/home/konkov/.config/nvim/docs/core/notation-reference.md:1)
- Plugin wiring:
  [docs/core/plugin-map.md](/home/konkov/.config/nvim/docs/core/plugin-map.md:1)
- Root/workspace behavior:
  [docs/core/root-detection-policy.md](/home/konkov/.config/nvim/docs/core/root-detection-policy.md:1)
  [docs/core/neo-tree-cwd-behavior.md](/home/konkov/.config/nvim/docs/core/neo-tree-cwd-behavior.md:1)
  [docs/python/python-venv-behavior.md](/home/konkov/.config/nvim/docs/python/python-venv-behavior.md:1)
- Java-specific custom work:
  [docs/java/java-debugging.md](/home/konkov/.config/nvim/docs/java/java-debugging.md:1)
  [docs/java/java-workflow.md](/home/konkov/.config/nvim/docs/java/java-workflow.md:1)
  [docs/java/java-leetcode-debugging.md](/home/konkov/.config/nvim/docs/java/java-leetcode-debugging.md:1)
  [docs/java/java-test-workflow.md](/home/konkov/.config/nvim/docs/java/java-test-workflow.md:1)
