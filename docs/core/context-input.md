# Input, Keymaps and Which-key

Part of [session context](session-context.md). Layout-neutral (Russian ЙЦУКЕН) input, direction model, which-key, clipboard, MCP checks.

## Start Here

- `<leader>pe` shows the selected Python, loaded project `.env` path, current
  values of its variables, and effective merged PATH.

- Venv picker selection is bound to its originating Python buffer by
  `util.python_venv_picker`. Upstream resolves the alternate/first Python buffer
  while the popup is open, which can save the selection to the wrong project.
  The helper also records the buffer selection when the interpreter is already
  active (upstream otherwise returns before updating buffer memory/cache).

- [docs/core/crash-course.md](crash-course.md): practical usage guide
- [docs/core/plugin-map.md](plugin-map.md): plugin inventory and wiring
- [docs/core/nvim-nav.md](nvim-nav.md): focused navigation cheat sheet
- [docs/core/buffers-windows-tabs.md](buffers-windows-tabs.md): buffer/window/tab mental model
- [docs/git/fix-empty-git-object-lazygit-crash.md](../git/fix-empty-git-object-lazygit-crash.md): LazyGit/Git recovery for empty
  object files
- [docs/python/python-venv-behavior.md](../python/python-venv-behavior.md): Python venv behavior

## Input Model

- Codex has a global `nvim` MCP server running
  `~/.local/bin/nvim-mcp` (`nvim-mcp==1.1.1`, installed with
  `uv tool install nvim-mcp==1.1.1`). It discovers native Neovim RPC sockets;
  no Neovim plugin or fixed shared socket is needed. Use `connect` with the
  intended socket when multiple instances are running, then inspect state,
  send mappings/commands, and query diagnostics. Restart Codex if newly
  registered tools are absent. Reinstall with the command above and register
  with `codex mcp add nvim -- ~/.local/bin/nvim-mcp` on a new host.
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
  [lua/config/options.lua](../../lua/config/options.lua)
  before plugin setup so `which-key` can install its trigger mapping correctly.
- Which-key declares `<leader>` as an explicit manual trigger and wraps
  `which-key.triggers.suspend()` with a same-mode reattach guard. This prevents
  leader-prefix popups from going dead after a popup timeout/cancel path until
  Neovim is restarted.
- Diffview close also refreshes which-key trigger state through
  [lua/util/which_key_refresh.lua](../../lua/util/which_key_refresh.lua).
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
  [lua/util/clipboard.lua](../../lua/util/clipboard.lua):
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
- Plain `j/k` are remapped in [lua/config/keymaps.lua](../../lua/config/keymaps.lua#L61).
- Modifier variants are aligned to the same model where practical:
  `<C-j>` lower window, `<C-k>` upper window, `<A-j>` move line/selection down,
  `<A-k>` move line/selection up.
- `[w` and `]w` cycle to the previous/next window. They complement spatial
  window movement on `<C-h/j/k/l>`, while preserving the bracket-prefix pattern
  used by buffer and tab navigation.
- `<leader>ws` equalizes split widths and heights in the current tab, including
  fixed-size sidebars. Their fixed-size settings are restored afterward.
- Telescope is configured so `<C-j>` means next/down and `<C-k>` means
  previous/up in pickers. See [lua/plugins/editor.lua](../../lua/plugins/editor.lua#L186).
- Glance is configured consistently: `j` next/down, `k` previous/up. See
  [lua/plugins/glance.lua](../../lua/plugins/glance.lua#L48).
- Glance is pinned to the fork branch `javanoo6/glance.nvim` /
  `fix/fs-read-nil-glance-list` because upstream `list.lua` can crash when
  `vim.loop.fs_read()` returns `nil` for bad `file://` locations from some
  LSPs (seen with Helm/YAML).
- Glance `winbar` is intentionally disabled. Its winbar renderer forwards
  decompiled `jdt://...` Java paths through the statusline parser without
  escaping percent-encoded segments, which breaks JDK/decompiled navigation
  with `E539`. See [lua/plugins/glance.lua](../../lua/plugins/glance.lua#L104).
- Plugin-local mappings still need explicit overrides when their default
  `j/k` or `<C-j>/<C-k>` behavior diverges from this config's movement model.
