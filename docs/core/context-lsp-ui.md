# LSP and UI Decisions

Part of [session context](session-context.md). Diagnostics, code actions, completion, rename, Glance, noice, bufferline.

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
- LSP rename uses [lua/util/lsp_rename.lua](../../lua/util/lsp_rename.lua)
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
  [lua/util/inlay_hints.lua](../../lua/util/inlay_hints.lua)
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
  [lua/util/yank_history.lua](../../lua/util/yank_history.lua).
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
  [lua/util/ui_debug.lua](../../lua/util/ui_debug.lua).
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
