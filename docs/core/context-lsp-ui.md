# LSP, Completion and UI Decisions

Part of [session context](session-context.md). Diagnostics, code actions, completion, rename, Glance, Noice, UI inspection, DAP UI.

## LSP & Navigation

- `gd`/`gR`/`gy`/`gI` use Glance instead of raw LSP jumps; Glance and Neo-tree preview scrolling use plugin-local `<C-u>`/`<C-d>` (normal buffers use `<C-d>`
  for line duplication).
- `<leader>cs` opens Trouble document symbols on the left with focus (`q` closes).
- `<leader>ca` / `<A-CR>` use `actions-preview.nvim`, falling back to native `vim.lsp.buf.code_action()` on setup/runtime failure.
- In Java extract-to-local-variable, focus may move to the rename prompt; use `<C-w>w` or `<C-w>p` to switch windows.
- [lua/util/lsp_rename.lua](../../lua/util/lsp_rename.lua) wraps each client's rename handler once to refresh inlay hints after successful edits; `<leader>cr`
  routes Java renames strictly to `intellij` (`tests/lsp_rename.lua`).
- Inline diagnostics come from `tiny-inline-diagnostic.nvim` (restored from `persist-toggle` on LSP attach, toggled with `<leader>ud`).
- [lua/util/inlay_hints.lua](../../lua/util/inlay_hints.lua) manages native `vim.lsp.inlay_hint` (`<leader>uh`); Go and Python clear stale hints on edit, while
  Java uses native updates.
- Hover and signature-help floats use rounded borders via explicit `vim.lsp.handlers` (no global monkey-patching).
- `<leader>ll` opens `vim.lsp.log.get_filename()` directly (no `:LspLog` command).

## Completion (`blink.cmp`)

- `saghen/blink.cmp` (`v1.*`) owns LSP, signature, path, snippet (`LuaSnip`), buffer, and cmdline completion, plus completion auto-brackets.
- Default sources: `lazydev`, `lsp`, `path`, `snippets`, `buffer`; Markdown/text/gitcommit use `path`, `snippets`, `buffer`.
- `util.completion_buffers` restricts buffer-word indexing to the current buffer and visible splits in the current tab (excluding special buffers), capped at
  512 KiB per buffer / 1 MiB total (`min_keyword_length = 4`).

## UI, Yanky & DAP

- `snacks.nvim` owns indent guides, notifications (`<leader>uN`), floating terminal (`<A-a>`/`<A-c>`), `vim.ui.input` / `vim.ui.select`, and Neo-tree image
  previews.
- Noice owns cmdline/message UI (backed by `snacks.nvim` notifier); hover/signature rendering is disabled there, and inlay-hint errors are not suppressed.
- `<C-CR>` / `<leader>Hy` open Yanky's Telescope picker via [lua/util/yank_history.lua](../../lua/util/yank_history.lua) (Normal `y` copies without pasting;
  `<C-x>` / Normal `d` re-indexes remaining entries to fix upstream stale-index deletion; `Esc` closes). `<C-A-CR>` opens the built-in ring picker via
  `vim.ui.select`.
- Reference highlighting style is managed in `util/init.lua` (`<leader>uu` underline, `<leader>uH` background).
- [lua/util/ui_debug.lua](../../lua/util/ui_debug.lua) provides `:UiInspect` (`<leader>ui`), `:UiToggleTreesitter` (`<leader>uT`), and `:UiToggleIlluminate` (
  `<leader>uI`).
- DAP virtual text masks values matching secret terms (`secret`, `api_key`, `apikey`, `token`, `password`, `passwd`, `credential`, `authorization`).
- `nvim-dap-ui` is the shared debugger UI (managed by `util.debug_ui`): opens on stops, closes on exit unless `<leader>dU` keep-open is enabled.
