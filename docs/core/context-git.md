# Git and Merge Decisions

Part of [session context](session-context.md). LazyGit, Diffview, conflict markers, live hunks.

## Git / Merge Decisions

- Diffview is the primary repo/file history and merge-view tool.
- LazyGit is customized via both user config and repo-local
  [lazygit/config.yml](../../lazygit/config.yml).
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
  [scripts/lazygit-unstash.sh](../../scripts/lazygit-unstash.sh).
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
  [scripts/lazygit-open-in-nvim.sh](../../scripts/lazygit-open-in-nvim.sh),
  which closes the LazyGit float through
  [lua/util/lazygit_open.lua](../../lua/util/lazygit_open.lua)
  and opens the selected file with `:edit` through the current Neovim `$NVIM`
  server in the same tab/window context instead of a new tab.
  This avoids Linux `xdg-open` / GNOME text editor for changed files while
  preserving `e` as LazyGit's editor action.
  [lua/util/lazygit_config.lua](../../lua/util/lazygit_config.lua)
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
  [lua/plugins/git.lua](../../lua/plugins/git.lua) with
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
  [lua/util/live_hunks.lua](../../lua/util/live_hunks.lua).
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
  [docs/plans/code-action-cleanup-highlight-plan.md](../plans/code-action-cleanup-highlight-plan.md)
  tracks unimplemented code-action cleanup highlighting. Toggle persistence is
  implemented through `persist-toggle.nvim`; the old local-helper proposal in
  [docs/plans/persist-toggle-state-task.md](../plans/persist-toggle-state-task.md)
  is superseded.
