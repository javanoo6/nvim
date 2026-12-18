# Input, Keymaps and Which-key

Part of [session context](session-context.md). Layout-neutral (Russian ЙЦУКЕН) input, direction model, which-key, clipboard, MCP checks.

## Direction Model & Core Options

- Standard Vim directions everywhere: `h` left, `j` down, `k` up, `l` right.
    - Aligned modifiers: `<C-j>` lower window, `<C-k>` upper window, `<A-j>`/`<A-k>` move line/selection down/up.
    - `[w` / `]w` cycle previous/next window; `<leader>ws` equalizes splits (restoring fixed-size sidebars afterward).
    - Telescope uses `<C-j>` next/down, `<C-k>` previous/up ([lua/plugins/editor.lua](../../lua/plugins/editor.lua)).
    - Glance uses `j` next/down, `k` previous/up ([lua/plugins/glance.lua](../../lua/plugins/glance.lua)).
    - Override plugin-local `j/k` or `<C-j>/<C-k>` defaults whenever they diverge from this model.
- `<leader>` is `<Space>` (placeholder mapping set in [lua/config/options.lua](../../lua/config/options.lua) before plugin setup so which-key attaches cleanly).
- `timeoutlen = 500`, `smoothscroll = true`, `mouse = ""` (`<leader>um` toggles mouse).
- Remote-plugin providers (Node, Perl, Python 3, Ruby) are intentionally disabled.
- `snacks.terminal` runs `zsh` explicitly (`<A-a>` toggle, `<A-c>` hide in terminal mode) and disables `term_normal` so a single `<Esc>` exits terminal mode via
  the global `t` mapping instead of Snacks' double-escape default. The toggle hides visible terminals in the current tab even after its cwd changes, then uses
  the current cwd the next time it opens a terminal.
- Intentional keymap aliases kept by preference (do not deduplicate):
    - Window resize: `<C-Up/Down/Left/Right>` and `<M-Up/Down/Left/Right>`.
    - Visual line move: `<A-j/k>` and IntelliJ-style `<C-S-Down/Up>`.
    - Telescope: `<leader><space>` and `<leader>ff` (find files in cwd); `<leader>Hc` and `<leader>:` (command history).
    - Yank history: `<C-CR>` and `<leader>Hy`.
    - LazyGit: `<leader>Gg` and `<A-g>`.
    - Buffer / tab cycling: `<S-h/l>` and `[b` / `]b`; `[<tab>` / `]<tab>` and `<leader><tab>[` / `<leader><tab>]`.

## Russian ЙЦУКЕН Layout Support

- `util.input` wires layout-neutral adapters (`util/input/adapters/`) to a shared normalizer (`util.input.normalizer`) with no OS layout detection needed.
    - English passes through unchanged; Russian maps physical ЙЦУКЕН keys to US QWERTY.
    - Normal/Visual commands use `langmap` (`langremap` off so mapping RHS is not re-translated); `р/о/л/д` move `h/j/k/l`; `Space й й` runs `<leader>qq`.
    - Inserted, search, and command-line text stay Russian.
- Explicit aliases cover gaps where `langmap` alone fails:
    - Plain-letter aliases in Normal/Visual/Operator-pending (e.g. `Р/Д` and `<S-р>/<S-д>` hit Bufferline's `H/L`). Kept out of Insert/Cmdline/Select.
    - Recursive Alt, Ctrl, and Ctrl+Alt aliases across Normal, Visual/Select, Operator-pending, Insert, Cmdline, and Terminal modes (e.g. `Alt+п` -> `<A-g>`
      LazyGit, `Alt+ф` -> `<A-a>` Snacks terminal, `Alt+с` -> `<A-c>` hide terminal).
    - `util.input.adapters.which_key` translates `state.getchar()` using raw UTF-8 `getcharstr()` (avoids K_SPECIAL byte issues with `<C-р>`/`<S-р>`).
    - `FileChangedShell` prompt normalizes `O/Щ` (keep), `L/Д` (reload), `A/Ф` (reload + re-detect).
    - Plugin-specific sequences: Comment.nvim `псс` -> `gcc`; marks.nvim `ьъ`/`ьх` -> `m]`/`m[`; mini.ai `iц`/`aц` fallback for word objects (so `пыфшц` works
      in mini.surround).
- Tests: `tests/input_normalizer.lua`, `tests/compatibility.lua`, and LazyGit checks.

## Which-key Recovery

- `<leader>` is an explicit manual trigger; `which-key.triggers.suspend()` is wrapped with a same-mode reattach guard so popups do not go dead after
  timeout/cancel.
- Setup seeds the current buffer once (handles session restore entering a buffer before `BufEnter`).
- [lua/util/which_key_refresh.lua](../../lua/util/which_key_refresh.lua) refreshes triggers on Diffview close, after `which-key.buf.clear()` (LSP attach/detach,
  silent buffer switches), and on `RecordingLeave` (deferred during macros). `:WhichKeyRefresh` rebuilds manually.
- [lua/util/which_key_sections.lua](../../lua/util/which_key_sections.lua) wraps `which-key.view.show()` for the `<leader>` root popup only, rendering four
  titled thematic columns (`Navigation`, `Code`, `UI & Layout`, `Git & Tools`). Submenus, filtered views, and narrow terminals fall back to upstream layout.

## Clipboard & Glance

- [lua/util/clipboard.lua](../../lua/util/clipboard.lua) resolves clipboard tools to absolute paths before enabling `unnamedplus`, falling back to plain
  registers if none exist.
- Glance is pinned to upstream `dnlhc/glance.nvim`, which falls back to buffer lines when reading a `file://` URI returns `nil`.
- Glance's winbar stays disabled in the local Java preview layout.

## Neovim MCP Verification

- Global `nvim` MCP server (`~/.local/bin/nvim-mcp`, `nvim-mcp==1.1.1`) discovers native Neovim RPC sockets. Connect by socket path when multiple editors are
  open.
- `send_keys` prepends Escape; use `send_command` with `lua vim.api.nvim_input(...)` for Insert/Terminal mode checks.
