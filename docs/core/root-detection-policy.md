# Root Detection Policy

Shared root detection lives in [lua/util/init.lua](../../lua/util/init.lua) so navigation, UI, and pickers agree on "project root".

## Shared API (`require("util")`)

- `get_root(bufnr)` — main buffer root resolver
- `get_root_basename(bufnr)` — display label for UI
- `get_marker_root(bufnr)` — nearest marker root
- `get_lsp_root(bufnr)` — best matching LSP workspace root
- `get_root_from_path(path)` — marker root for an arbitrary path
- `root_patterns` — single source of truth for shared markers (`.git`, `_darcs`, `.hg`, `.bzr`, `.svn`, `lua`, `Makefile`, `package.json`, `go.mod`, `pom.xml`,
  `build.gradle`, `build.gradle.kts`, `settings.gradle`, `settings.gradle.kts`, `pyproject.toml`, `setup.py`, `Cargo.toml`)

## Resolution Order

1. Nearest marker root is the default.
2. LSP root refines it only if equal to or inside the marker root (broader LSP roots are rejected).
3. If no marker root exists, fall back to LSP root.
4. Explicit `:cd`, `:lcd`, or `:tcd` inside the detected root narrows scope when it contains the file.
5. Final fallback: current working directory.

## Consumers & Caching

- **Uses shared root:** Neo-tree (`<leader>E`), Telescope root pickers (`<leader>fF`/`<leader>fG`), picker defaults, Trouble project filter, and lualine root
  label.
- **Caching:** Navigation resolves uncached. Lualine alone uses `util.statusline_root.get()` (1-second single-entry cache keyed by buffer, filename, and all cwd
  scopes; invalidated immediately on writes, renames, cwd changes, LSP attach/detach, and focus). Verified by `make check-config`.

## Intentional Exceptions

- **`project.nvim`** ([lua/plugins/projects.lua](../../lua/plugins/projects.lua)): `manual_mode = true` with upstream LSP-first defaults. Never auto-`cd`s on
  open; explicit `:ProjectRoot` / picker changes global cwd, which `util.get_root()` then respects.
- **Neotest** ([lua/plugins/neotest.lua](../../lua/plugins/neotest.lua)): Uses language-specific test roots (Go module, Maven/Gradle module, Python marker).
  Preserves editor cwd and explorer scope.
- **Obsidian / LeetCode**: Fixed configured workspace/storage directories.
- **Linting** ([lua/plugins/linting.lua](../../lua/plugins/linting.lua)): Tool-specific cwds (Selene uses config root; Ruby uses RVM helper).

## Rule For New Plugins

Choose one scope model: project-root aware (reuse `util.get_root`), cwd-aware (`get_explorer_cwd`), or genuinely domain-specific. Do not invent duplicate marker
lists.
