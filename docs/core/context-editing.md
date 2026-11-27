# Preferences and Core Editing Deviations

Part of [session context](session-context.md). Persistent preferences, formatting, Markdown preview, motions and text-object overrides.

## Persistent Preferences

- `javanoo6/persist-toggle.nvim` loads before other eager plugins (priority 10000).
  [lua/util/preferences.lua](../../lua/util/preferences.lua)
  owns all 26 registered defaults, their setters, and plugin command bridges.
  [docs/core/preferences.md](preferences.md)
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
