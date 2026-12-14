# Preferences and Core Editing Deviations

Part of [session context](session-context.md). Persistent preferences, formatting, Markdown and PDF viewing, motions, and text-object overrides.

## Persistent Preferences

- `javanoo6/persist-toggle.nvim` loads first (priority 10000); [lua/util/preferences.lua](../../lua/util/preferences.lua) owns all 26 registered defaults,
  setters, and command bridges. Full table in [preferences.md](preferences.md).
- State persists at `stdpath("state") .. "/persist-toggle/state.json"`. Manage with `:PersistToggleInfo`, `:PersistToggle`, `:PersistToggleSet`,
  `:PersistToggleReset`, `:PersistToggleResetAll`.
- Plugin setup consumes saved values rather than overriding them. Native `ASToggle`, `TinyInlineDiag`, and Gitsigns display commands persist the same state as
  their keymaps. `<leader>Sa` persists `session_autosave`; auto-session's safety disables remain temporary.
- Editing options apply to normal file windows and future defaults, leaving special plugin windows untouched and overriding saved session local options on
  restore. Markdown/text/gitcommit keep wrap/spell on until an explicit saved override exists.
- Debug-test keys and DAP init always close the Neotest summary and never auto-open it; `util.neotest_summary` restores an editing split (clearing `winfixbuf`)
  if the summary was the last nonfloating window. Regular runs honor `test_summary_on_run`; `<leader>tl` forces integrated strategy.
- Verified by `tests/persist_preferences.lua` and `tests/neotest_scope.lua`.

## Formatting

- Conform (`util.format`) is the single formatting owner.
- Agents format explicit files with `./format.sh FILE...` (runs formatter-only Neovim synchronously with Mason PATH and `util.format`; fails nonzero on
  missing/unsupported files or formatter errors).
- Astro uses Prettier + `prettier-plugin-astro` (nearest project install, fallback `stdpath("data")/astro-formatter`). CSS/JS/TS/JSX/TSX/MJS use Prettier.

## Markdown Preview & Notes

- `delphinus/md-render.nvim` lazy-loads on `:MdRender` or `<leader>m*`: `<leader>mt` swap in window, `<leader>ms` vertical live split, `<leader>mp` float.
  Scaled headings and insert auto-toggle are off.
- `util.markdown_preview` closes rendered splits from either side (restoring source if closed) via upstream `md_render_state`.
- Mermaid renders locally via `mmdc` + Kitty graphics. On Linux, sets `PUPPETEER_EXECUTABLE_PATH` to system `google-chrome`/`chromium` if unset (avoids
  Puppeteer Chrome sandbox issues on Ubuntu).
- `util.markdown_mermaid` provides `<leader>mmw+/-` (20 cols) and `<leader>mmh+/-` (20 rows) backed by persisted `mermaid_width` (78) / `mermaid_height` (25).
- `util.markdown_images` clears/suppresses image placements during cmdline entry (keeps diagrams from covering Noice's command palette) and repaints
  synchronized preview windows on `WinScrolled`.
- [after/ftplugin/markdown.lua](../../after/ftplugin/markdown.lua) keeps wrap/spell local (cleaned up on filetype change) and binds `<CR>` to follow heading
  slug links outside Obsidian vaults.
- Obsidian resolves `~/Obsidian` and opens external links via `vim.ui.open()`.

## PDF Reading

- `r-pletnev/pdfreader.nvim` opens `.pdf` buffers and uses Snacks for page images and Telescope for its own pickers. Page rendering needs Kitty or Ghostty,
  ImageMagick, and Ghostscript. Text extraction uses Poppler.
- In a PDF buffer, `gp` (`пз` on ЙЦУКЕН) prompts for a page number.
- The general Telescope file pickers exclude `.pdf` files. Open PDFs by path or from Neo-tree or Oil.

## HTML Terminal Preview

- [lua/util/html_preview.lua](../../lua/util/html_preview.lua) renders HTML buffers to PNG via headless `chromium`/`google-chrome` (`$HTML_PREVIEW_BROWSER`
  override) and displays them in a split or floating window through `snacks.image.buf.attach`.
- Keymaps under `<leader>v` (`Space м` on ЙЦУКЕН): `<leader>vs` vertical split toggle, `<leader>vp` float toggle, `<leader>vr` refresh, `<leader>vm`
  mobile/desktop viewport toggle (`390x844` / `1280x900`), `<leader>vb` open in system browser. Command:
  `:HtmlPreview [split|float|refresh|close|browser|mobile|desktop|size <w> <h>]`.
- Preview buffers map `q` (and `<Esc>` in floats) to close, `r` to refresh, `m` to toggle mobile/desktop viewport. Open previews auto-refresh on `BufWritePost`;
  unsaved buffers render via a temporary cache HTML file with `<base href="file://<dir>/">` so relative assets resolve.

## Animated GIF Viewer

- [lua/util/gif_viewer.lua](../../lua/util/gif_viewer.lua) intercepts `*.gif`/`*.GIF` buffers via `BufReadCmd` (and blocks accidental writes via `BufWriteCmd`),
  registers `gif` filetype to avoid `snacks.bigfile` false positives, decodes coalesced frames and per-frame delays asynchronously via ImageMagick (`magick` /
  `convert`) with disk caching under `stdpath("cache")/gif-viewer`, and streams Kitty Graphics Protocol animations (`a=t`, `a=f`, `a=a`) over Unicode
  placeholders (`U=1`) using IDs disjoint from `snacks.image` (`0x2000..0x3FFF`).
- Falls back to `snacks.image.buf` when the terminal supports Kitty graphics without Unicode placeholders.
- Buffer-local controls (EN / RU ЙЦУКЕН): `p` (`з`) play/pause, `h`/`l` (`р`/`д`) or `<Left>`/`<Right>` step frames, `r` (`к`) restart, `q` (`й`) close.
  Commands: `:GifTogglePlay`, `:GifReload`. Verified by `tests/gif_viewer.lua`.

## Motions, Keymaps & Treesitter

- `$` and `^` are swapped (`$` = first non-blank, `^` = end of line).
- Plain `j/k` move by display lines; counted `5j`/`5k` move by real lines.
- `<C-s>` saves in normal/insert/visual/select modes.
- `<C-d>` duplicates current line or whole selected lines (using live anchor/cursor, not stale marks).
- `ga` / `gA` splits text from cursor onto a new line above / below.
- `J` is disabled to prevent accidental joins.
- `<leader>bd` deletes the current buffer without collapsing splits.
- `[<Tab>` / `]<Tab>` switch previous/next tab.
- Direct `af/if/ac/ic` belong to `nvim-treesitter-textobjects`; `mini.ai` provides block/tag/quote/bracket objects plus next/prev variants (`anf/alf`,
  `inf/ilf`, class equivalents).
- Treesitter maps filetype aliases (`sh`, JSX, TSX, `yaml.helm-values`), skips broken/missing parsers with a warning, and leaves Markdown/YAML on stock
  indentation. Both `markdown` and `markdown_inline` are explicit install targets.
- Incremental selection calls `vim.treesitter._select` directly: `<CR>`/`<A-o>` start, `<CR>`/`<Tab>`/`<A-o>` expand (using live visual anchor), `<S-Tab>`/
  `<A-i>` shrink, `<BS>` next sibling.
