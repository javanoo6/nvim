# Neovim Session Context

Short index of local behavior that differs from upstream plugin defaults. Read
this first; open a topic file only when the work touches that area.

Update the matching topic file when:

- a key behavior differs from upstream plugin defaults
- you add repo-specific helper code or workflow glue
- you make a decision that future sessions should preserve

## Topic files

| Area                                                                   | File                                             |
|------------------------------------------------------------------------|--------------------------------------------------|
| Input layouts (Russian), direction model, which-key, clipboard, MCP    | [context-input.md](context-input.md)             |
| Persistent preferences, formatting, Markdown/PDF, and motion overrides | [context-editing.md](context-editing.md)         |
| Neo-tree, Telescope scope, roots, sessions, frequent roots             | [context-files-roots.md](context-files-roots.md) |
| Java / IntelliJ LSP / neotest-java                                     | [context-java.md](context-java.md)               |
| C/C++ toolchains, LeetCode helpers                                     | [context-toolchains.md](context-toolchains.md)   |
| LSP, completion, rename, Glance, UI                                    | [context-lsp-ui.md](context-lsp-ui.md)           |
| LazyGit, Diffview, conflicts, live hunks                               | [context-git.md](context-git.md)                 |

## Rules to keep in mind

- Directions: `h` left, `j` down, `k` up, `l` right. Plugin-local `j/k` and
  `<C-j>/<C-k>` follow it (Telescope, Glance, windows, line moves).
- Every English-layout keymap must work on the Russian ЙЦУКЕН physical keys.
  Use `util.input` (shared normalizer, `langmap`, which-key adapter); add aliases
  for plugin input loops it does not cover. Test both layouts.
- `<leader>` is space. `timeoutlen=500`, mouse off (`<leader>um` toggles).
- `$` and `^` are swapped; `J` is disabled; `<C-s>` saves; `<C-d>` duplicates
  a line/selection; `<leader>bd` deletes a buffer without collapsing splits.
- Durable toggles go through `persist-toggle.nvim` and
  [lua/util/preferences.lua](../../lua/util/preferences.lua); see
  [preferences.md](preferences.md). Plugin setup consumes saved values; it does not override them.
- One formatter owner: Conform via `util.format`. Agents run `./format.sh FILE...`.
- `<leader>e` uses the explorer cwd; `<leader>E` uses the project root.
  Telescope grep keys are literal (`--fixed-strings`); regex has its own keys.
  Telescope searches under `<leader>f` allow 5,000 selectable rows. Ignored-file grep previews load after the selection settles.
  The Telescope prompt counter tracks the selected result.
- Several upstream plugins are patched or forked (Glance fork, which-key trigger
  guards, Markdown image/Mermaid hooks, neotest consumers). Registry and removal
  criteria: [compatibility-patches.md](compatibility-patches.md). Re-check them on upgrades.
- Java is heavily customized: read [../java/java-workflow.md](../java/java-workflow.md) first.
- Node/Perl/Python3/Ruby remote-plugin providers are disabled on purpose.

## Deep-Dive Docs

- Usage: [crash-course.md](crash-course.md), [nvim-nav.md](nvim-nav.md),
  [notation-reference.md](notation-reference.md), [buffers-windows-tabs.md](buffers-windows-tabs.md)
- Plugins: [plugin-map.md](plugin-map.md)
- Roots/workspace: [root-detection-policy.md](root-detection-policy.md),
  [neo-tree-cwd-behavior.md](neo-tree-cwd-behavior.md),
  [../python/python-venv-behavior.md](../python/python-venv-behavior.md)
- Git recovery: [../git/fix-empty-git-object-lazygit-crash.md](../git/fix-empty-git-object-lazygit-crash.md)
- Java: [java-debugging](../java/java-debugging.md),
  [java-workflow](../java/java-workflow.md),
  [java-leetcode-debugging](../java/java-leetcode-debugging.md),
  [java-test-workflow](../java/java-test-workflow.md)
