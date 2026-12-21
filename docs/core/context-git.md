# Git and Merge Decisions

Part of [session context](session-context.md). LazyGit, Diffview, conflict markers, Gitsigns, live hunks.

## LazyGit

- Opens via `<leader>Gg` or `<A-g>` in a 0.9-scale rounded float, merging global LazyGit config (`lazygit --print-config-dir`) with
  repo-local [lazygit/config.yml](../../lazygit/config.yml) (dark selected-line background, 25% side panel).
- `util.lazygit_focus` auto-selects the current dirty file in the Files panel on open (recognizes `Search:` and `Filter:` prompts in LazyGit 0.58/0.66).
- Switch worktrees with `Space` in the Worktrees panel. On quit (`q` or `й`), Neovim follows the selected directory in the same tab and opens the corresponding
  file when it exists. If the file is absent, the active window opens an empty buffer. Existing buffers retain their edits. `Q` skips the directory handoff.
- `o` runs [scripts/lazygit-open-in-nvim.sh](../../scripts/lazygit-open-in-nvim.sh) via `NVIM_LAZYGIT_OPEN_HELPER` (`util.lazygit_config`) to close the float
  and `:edit` the file in the current `$NVIM` tab/window; `e` keeps LazyGit's editor action.
- Stash panel `Space` (apply) and `g` (pop) run [scripts/lazygit-unstash.sh](../../scripts/lazygit-unstash.sh): leaves restored changes unstaged while
  preserving pre-existing staged index content (`tests/lazygit_unstash.lua`).
- Standalone LazyGit can use the same config via a [symlink](prerequisites.md#lazygit-and-personal-integrations). The config includes a `п` alias for popping a
  stash.
- Shared global Git defaults live in [git/config](../../git/config) (`submodule.recurse = true`) and are included from `~/.gitconfig` via `include.path`
  ([prerequisites](prerequisites.md#lazygit-and-personal-integrations)).
- `util.input.adapters.lazygit` adds Russian ЙЦУКЕН command aliases (`о/л` move, `й` quit) while preserving Russian text input whenever LazyGit shows the
  cursor (`b:lazygit_russian_text_input`).
- Inside LazyGit:
    - `keybinding.universal.prevBlock` is `<disabled>` so `<Left>` does not accidentally switch panels (`h`, `1..5`, `<S-Tab>` still work).
    - `<A-m>` (`<A-ь>`) closes LazyGit and opens Diffview in a full tab in the same Neovim.
    - `<A-a>` quits LazyGit first, then opens `snacks.terminal` so floats do not stack.
    - `<C-h/j/k/l>` pass through to LazyGit and nested merge editors.

## Diffview & Conflict Resolution

- Diffview is the primary repo/file history and 3-way merge tool; dynamic branch/ref helpers call `vim.cmd.DiffviewOpen(...)`.
- Mergetool finish/abort keys work in both classic `nvimdiff` and LazyGit's nested Diffview: `<leader>GQ` (`:wqa`), `<leader>GA` (`:cq`).
- `git-conflict.nvim` handles inline markers (`<leader>Co/Ct/Cb/C0`, `]x`/`[x`). Diagnostic suppression is handled locally
  in [lua/plugins/git.lua](../../lua/plugins/git.lua) via `vim.diagnostic.enable(false, { bufnr = ... })` because release 2.1.0 calls removed
  `vim.diagnostic.disable()`.
- `<leader>GC` / `:GitConflictMarkers` scans tracked working-tree files for complete conflict blocks (skipping Markdown fences), populates quickfix, and opens a
  3-pane marker-derived merge tab (`<leader>Cm` / `:GitConflictMerge` for current buffer, `<leader>Gq` to close, `:GitConflictMarkers!` for quickfix only).

## Gitsigns & Live Hunks

- Buffer-local hunk commands live under `<leader>Gh*`; delete/topdelete signs use visible markers.
- `]h`/`[h` navigate unstaged hunks; `]H`/`[H` (and Russian `ъР`/`хР`) navigate staged hunks.
- [lua/util/live_hunks.lua](../../lua/util/live_hunks.lua) (`<leader>ug` / `:LiveHunksToggle`) opens a half-width right-side scratch view of unstaged hunks
  driven solely by Gitsigns `get_hunks()` (no extra Git subprocesses), synced via `GitSignsUpdate` and `WinScrolled` (`tests/live_hunks.lua`).
