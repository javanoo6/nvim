# Neovim Configuration Audit & Enhancement Checklist

Audit date: `2026-12-21` (Neovim `0.12.2`, cold startup `~34.1 ms`).

Use the checkboxes below to track progress as items are resolved or intentionally skipped.

## Agent Implementation Guardrails (from `AGENTS.md`)

- Preserve Vim directions (`h` left, `j` down, `k` up, `l` right).
- Every new or modified English-layout keymap must work on the equivalent physical Russian ЙЦУКЕН keys (`util.input` normalizer/adapters, plus explicit aliases
  for custom input loops). Verify both layouts.
- Durable toggles must register through `persist-toggle.nvim` and `lua/util/preferences.lua`.
- Update `docs/core/session-context.md` (and matching `context-*.md`), `docs/core/plugin-map.md`, and `docs/core/crash-course.md` whenever behavior or plugins
  change.
- Run `./format.sh FILE...` on every changed Lua and Markdown file, and ensure `make check` exits `0`.

---

## Phase 1: Hygiene & Config Fixes

- [ ] **Sync `lazy-lock.json` with installed checkouts and compatibility registry** —
  `make check` currently fails in `tests/compatibility.lua:57` because 49 plugins in `~/.local/share/nvim/lazy/` are at newer revisions than `lazy-lock.json`,
  while `docs/core/compatibility-patches.md` already records the newer disk revisions (e.g., `neotest` `fb84d872`, `auto-session` `6cde3874`, `nvim-nio`
  `21f5324b`, `neotest-python` `51c453d5`, `neotest-golang` `542cbaf3`, `neotest-java` `78d236da`). Reconcile `lazy-lock.json` with the verified installed
  checkouts (or restore intended pins and re-verify `docs/core/compatibility-patches.md`), then run `make check-compatibility` and `make check`.

- [ ] **Prune orphaned plugins from `lazy-lock.json`** —
  `lazy-lock.json` still contains `aerial.nvim` (removed in `32fc37b`) and `nvim-treehopper` (removed in `fa7aca9`), and `lua/util/init.lua:395` still mentions
  `aerial` in a comment. Clean removed plugin entries from `lazy-lock.json` and update the stale comment in `lua/util/init.lua`.

- [ ] **Remove stale `nvim-treehopper` mapping from documentation** —
  `docs/core/crash-course.md` (`Treesitter Text Objects` section, around line 334) still documents `m (visual/operator) — Select treesitter node`, which
  belonged to `nvim-treehopper` before `fa7aca9`. Remove the stale `m` table entry or point readers to Flash Treesitter (`S`) and incremental selection (
  `<CR>` / `<A-o>`).

- [ ] **Modernize Neovim 0.12 LSP hover & signature border configuration** —
  `lua/plugins/lsp.lua:78-85` overrides legacy global `vim.lsp.handlers["textDocument/hover"]` and `vim.lsp.handlers["textDocument/signatureHelp"]` only to
  inject `border = "rounded"`. Pass `{ border = "rounded" }` directly to `vim.lsp.buf.hover({ border = "rounded" })` and
  `vim.lsp.buf.signature_help({ border = "rounded" })` in `LspAttach` (or evaluate `vim.o.winborder = "rounded"` if consistent across floating UI plugins), and
  remove the global handler wrappers.

- [ ] **Review half-page downward scroll ergonomic gap (optional decision)** —
  `<C-u>` scrolls up half a page centered (`<C-u>zz` in `lua/config/keymaps.lua:422`), while `<C-d>` is intentionally IntelliJ-style duplicate line/selection (
  `lua/config/keymaps.lua:425-440`), leaving only full-page `<C-f>` for downward scrolling. Decide whether to keep as-is or bind a centered half-page down
  motion on a non-conflicting key (and document in `docs/core/crash-course.md`).

---

## Phase 2: Zero-Plugin Wins (Expose Existing `snacks.nvim` Capabilities)

`folke/snacks.nvim` is already loaded in `lua/plugins/ui.lua`. These features replace standalone plugins with zero extra dependencies or startup cost:

- [ ] **Expose `Snacks.gitbrowse` for GitHub/GitLab permalinks (replaces `gitlinker.nvim`)** —
  Add `<leader>Go` (open current file/line/visual range in browser) and `<leader>Gy` (copy permalink URL to clipboard via `util.clipboard` fallback) in Normal
  and Visual modes, with Russian ЙЦУКЕН verification and `which-key` descriptions under `<leader>G`.

- [ ] **Expose `Snacks.zen` / `Snacks.zen.zoom` distraction-free toggles (replaces `zen-mode.nvim`)** —
  Add `<leader>uz` (Zen float) and/or `<leader>uZ` (maximize/zoom current split) under `<leader>u`, verify Russian layout triggers, and add regression coverage
  in `tests/audit_plugins.lua`.

---

## Phase 3: High-Impact Plugin Additions (Zero Overlap with Current Stack)

- [ ] **Add `monaqa/dial.nvim` (smart `<C-a>` / `<C-x>` increment, decrement, and toggling)** —
  Upgrades `<C-a>`, `<C-x>`, `g<C-a>`, `g<C-x>` to cycle booleans (`true`/`false`), logical/comparison operators (`&&`/`||`, `==`/`!=`), visibility keywords (
  `public`/`private`), ISO dates, semver, hex colors, and visual-mode sequential numbers. Lazy-load on `<C-a>`, `<C-x>`, `g<C-a>`, `g<C-x>` (Normal + Visual),
  ensure Russian layout physical keys work identically, and add a headless test in `tests/audit_plugins.lua`.

- [ ] **Add `MeanderingProgrammer/render-markdown.nvim` (live in-buffer Markdown rendering)** —
  Complements read-only `delphinus/md-render.nvim` (kept for Mermaid `mmdc` + Kitty image previews/splits) by rendering headings, GFM tables, callouts (
  `> [!NOTE]`), checkboxes, and code-block borders live inside editable Markdown buffers (`~/Obsidian` and `docs/`) with cursor-line anti-conceal. Lazy-load on
  `ft = { "markdown" }`, add a durable toggle via `persist-toggle.nvim` / `lua/util/preferences.lua` (e.g., `<leader>mr` or `<leader>uM`; note `<leader>um` is
  already Mouse toggle), verify no conflict with `md-render.nvim` (`<leader>mt` / `<leader>ms` / `<leader>mp`) or `obsidian.nvim`, and document in
  `docs/core/crash-course.md`.

- [ ] **Add `mistweaverco/kulala.nvim` (JetBrains-compatible `.http` / `.rest` client)** —
  Runs IntelliJ-format `.http` / `.rest` files (`###` request blocks, `http-client.env.json` environments, GraphQL, cURL import/export) directly inside Neovim.
  Lazy-load strictly on `ft = { "http", "rest" }`, ensure Treesitter `http` parser is installed in `lua/plugins/treesitter.lua`, bind buffer-local `<leader>R*`
  or `<localleader>*` request keys with Russian layout parity, and document in `docs/core/plugin-map.md`.

- [ ] **Add `ThePrimeagen/refactoring.nvim` (Treesitter extract/inline & debug-print helpers)** —
  Brings structural extract function/variable, inline variable, and quick debug-print insertion/cleanup to Go, TypeScript, Lua, and C/C++ (complementing
  IntelliJ LSP for Java and `pylsp-rope` for Python). Lazy-load on keys under `<leader>c` or `<leader>r` (avoid colliding with existing `grug-far` `<leader>rg`/
  `rG`/`rR`/`rw`), verify Visual + Normal mode Russian layout mappings, and add test coverage.

---

## Phase 4: Optional / Domain-Specific Enhancements (Evaluate Before Adding)

- [ ] **Evaluate `danymat/neogen` (Treesitter docstring & annotation generator)** —
  Generates Javadoc, GoDoc, Python docstrings, JSDoc, and LuaCATS (`---@param`) templates wired into `LuaSnip` (`snippet_engine = "luasnip"`), lazy-loaded on a
  single keymap (e.g., `<leader>cn` or `<leader>cg`).

- [ ] **Evaluate `smjonas/inc-rename.nvim` (live inline buffer preview during LSP rename)** —
  Pairs with `noice.nvim` (`presets.inc_rename = true` in `lua/plugins/noice.lua`), provided `lua/util/lsp_rename.lua` preserves its custom IntelliJ Java client
  routing and `tests/lsp_rename.lua` continues to pass.

- [ ] **Evaluate `johmsalas/text-case.nvim` (quick identifier case conversion)** —
  Useful if `dial.nvim` case cycling alone is not enough and you want operator/LSP-rename case coercion (`snake_case`, `camelCase`, `PascalCase`, `UPPER_CASE`).
  Avoid `ga` / `gA`, which are already mapped to split-line in `lua/config/keymaps.lua:511-528`.

- [ ] **Evaluate `kristijanhusak/vim-dadbod-ui` (`+ vim-dadbod` `+ vim-dadbod-completion`)** —
  Only add if you want an in-editor SQL/NoSQL database explorer and query runner wired into `blink.cmp` for `sql`/`mysql`/`plsql` buffers.

---

## Explicitly Do Not Add (Already Covered or Intentionally Retired)

- **`fzf-lua` / full `snacks.picker` migration** — Telescope already has bespoke literal-vs-regex keys, deferred ignored-file grep previews, `N / M` selection
  status, and `actions-preview` / `obsidian` / `yanky` integrations.
- **`aerial.nvim` / `outline.nvim`** — Retired in `32fc37b` in favor of `Trouble symbols` (`<leader>cs`).
- **`nvim-treehopper`** — Retired in `fa7aca9` in favor of `flash.nvim` (`S`) and native `vim.treesitter._select`.
- **`mini.files`** — Redundant with `oil.nvim` + `neo-tree.nvim`.
- **`lspsaga.nvim` / `dropbar.nvim`** — Redundant with `glance.nvim`, `actions-preview.nvim`, and `nvim-treesitter-context`.
