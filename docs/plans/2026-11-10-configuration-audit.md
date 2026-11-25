# Configuration architecture and quality audit

Baseline: 2026-11-10. Tracker reviewed: 2026-11-25.

## Scope and evidence

This records the initial audit and provides a tracker for its recommendations.
It is not a completed line-by-line review of the entire repository. Inspected
areas include initialization, options/autocommands, LSP, completion, formatting,
linting, Treesitter, dependency declarations, the lockfile, and compatibility
documentation. Custom helpers and interactive workflows remain partly unverified.

Checks performed during the initial review:

- Installed Neovim reported 0.12.2.
- `make check-format` passed.
- `make check-lint` failed on `tests/markdown_images.lua:70`:
  Selene rejects `io.stderr:write` under the configured standard library.
- Repository status was unchanged; an existing untracked `doc/` directory remained.
- No full regression run, real LSP/debugger session, startup benchmark, formatter
  benchmark, or clean installation was performed.

Line references and the plugin table describe the November 10 baseline.
Use the [plugin map](../core/plugin-map.md) and `lazy-lock.json` for current
configuration and pins.

## Tracking rules

- Check a fix only after implementation and its verification checkpoints pass.
- Check an investigation once evidence and a decision are recorded; a decision
  to retain current behavior can close an investigation.
- Preserve item IDs in commits or follow-up notes for traceability.
- Record completion date, commit, validation, and any remaining limitations in
  the change log at the end of this document.
- If an item is rejected or deferred, record the reason instead of silently
  deleting it. Checkbox completion alone does not mean code was changed.
- Priorities: P0 correctness/reliability, P1 high-impact simplification,
  P2 maintainability, P3 optional measurement or enhancement.
- Confidence: Confirmed means observed code behavior or executed evidence;
  Likely and Needs verification are not established runtime defects.

## Overall assessment

The top-level architecture is appropriate. Startup is explicit:
`init.lua → config.options → config.lazy → config.keymaps → config.autocmds`.
Lazy imports feature-oriented specifications from `lua/plugins/`.

The largest maintenance burden is the custom integration layer: Java, Neotest,
sessions, and UI recovery depend on private APIs, closure upvalues, shadowed
modules, or replaced consumers. The compatibility registry and regression
coverage are strong safeguards, but do not make those contracts stable.

Keep the existing structure. Prefer small corrections and retiring individual
patches over a rewrite, generic language framework, or indiscriminate lazy loading.

## Open work and verification

Implemented portions are recorded under Completed at the bottom. These unchecked
items retain only the remaining work; they do not request reimplementation.

### P1 — Formatting policy verification

- [ ] **AUD-04:** Verify that both manual save and autosave write the file while
  skipping formatting with LSP-only errors and with linter-only errors. Basic
  autosave and explicit Python formatting with a live LSP error have passed.

### P2 — Maintainability and observability

- [x] **AUD-07:** Inventory the standard, standalone, and interactive test
  entrypoints. See [Regression entrypoints](#regression-entrypoints).
- [ ] **AUD-09:** Force actions-preview setup/invocation failure and verify that
  warnings retain the cause and native code actions still work.

## Deferred investigations

- **AUD-06 — Compatibility patches:** retain current patches. No supported
  replacement or upstream update was established. During upgrades, use the
  [patch registry](../core/compatibility-patches.md), reproduce failures without
  each patch, and retire only proven unnecessary fixes. Complete applicable
  interactive smoke checks before accepting replacements.
- **AUD-08 — RuboCop availability cache:** cached failures survive environment
  repair. Restarting is the current recovery path. Defer invalidation machinery
  or repeated synchronous probes until this causes practical workflow trouble.
- **AUD-11 — Save latency:** ten-second formatter budgets and autosave on buffer
  leave/focus loss are confirmed paths, not measured performance defects. Measure
  warm/cold formatting and navigation before changing automatic-save budgets.
- **AUD-12 — Startup/runtime profiling:** measure repeated empty/project startup,
  first and many-buffer completion, large-file highlighting, and filesystem root
  lookup costs before adding caches, cutoffs, or loading mechanisms.

Suggested profiling commands (output outside the repository):

```sh
nvim --startuptime /tmp/nvim-empty-startup.log
nvim --startuptime /tmp/nvim-project-startup.log path/to/representative/file
```

Use `:Lazy profile` too. Separate first launches from warm runs and session
restoration from ordinary startup. No performance problem was measured here.

## Rejected changes and retained behavior

- **AUD-03, broader allowlist:** reject changing activation for unrelated installed
  servers without evidence. The narrow JDTLS exclusion addresses Java ownership.
- **AUD-10, utility-module extraction:** reject for this change. Moving root and
  explorer state adds import churn without a demonstrated practical benefit.
- **AUD-13, plugin removals/presentation changes:** reject changes based solely on
  apparent overlap. Usage evidence is unavailable; preserve current workflows.

## Plugin disposition baseline

These are initial recommendations, not usage measurements or completed plugin
validation. Related plugins share rows; all audit lockfile entries are represented.
Use AUD-13 for discretionary removals and AUD-06 for private-contract changes.

| Plugins                                                                                                    | Purpose / concern                                                             | Action                               |
|------------------------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------|--------------------------------------|
| lazy.nvim                                                                                                  | Plugin loading; custom event uses internals                                   | Keep                                 |
| mason.nvim, mason-lspconfig.nvim, mason-tool-installer.nvim                                                | Tool installation and activation; overlapping declarations                    | Simplify configuration               |
| nvim-lspconfig                                                                                             | Maintained server definitions                                                 | Keep                                 |
| intellij-lsp.nvim                                                                                          | Java; substantial integration coupling                                        | Keep                                 |
| spring-boot.nvim                                                                                           | Spring dependency/integration; usage requires verification                    | Keep provisionally                   |
| nvim-lsp-file-operations, fidget.nvim                                                                      | File operations and progress                                                  | Keep                                 |
| nvim-cmp                                                                                                   | Completion owner                                                              | Keep                                 |
| cmp-nvim-lsp, cmp-path, cmp-cmdline, cmp_luasnip                                                           | Distinct completion sources                                                   | Keep                                 |
| cmp-buffer                                                                                                 | Buffer words; indexing patch and broad buffer scope                           | Simplify configuration               |
| cmp-nvim-lsp-signature-help                                                                                | Signature completion                                                          | Keep                                 |
| LuaSnip, friendly-snippets, lspkind.nvim                                                                   | Snippets and completion presentation                                          | Keep                                 |
| conform.nvim                                                                                               | Formatting owner                                                              | Keep                                 |
| nvim-lint                                                                                                  | Additional diagnostics; Node coupling                                         | Simplify configuration               |
| nvim-treesitter, nvim-treesitter-textobjects, rainbow-delimiters.nvim                                      | Parsing, objects, delimiter display                                           | Keep                                 |
| Comment.nvim, nvim-ts-context-commentstring                                                                | Context-aware commenting                                                      | Keep                                 |
| mini.ai, mini.surround, nvim-autopairs, better-escape.nvim                                                 | Editing conveniences                                                          | Keep                                 |
| telescope.nvim, telescope-fzf-native.nvim                                                                  | Shared picker/search stack                                                    | Keep                                 |
| neo-tree.nvim, nvim-window-picker                                                                          | Tree navigation; custom cwd/preview behavior                                  | Simplify configuration               |
| oil.nvim                                                                                                   | Editable directory workflow                                                   | Keep                                 |
| harpoon, project.nvim                                                                                      | Frequent files and project history                                            | Keep                                 |
| flash.nvim, nvim-spider, nvim-treehopper                                                                   | Different navigation models                                                   | Keep                                 |
| aerial.nvim, glance.nvim                                                                                   | Outline and navigation preview; Glance fork                                   | Keep                                 |
| actions-preview.nvim                                                                                       | Code-action diffs; elaborate custom presentation                              | Simplify configuration               |
| trouble.nvim, quicker.nvim, tiny-inline-diagnostic.nvim                                                    | Lists, editable quickfix, wrapped diagnostics                                 | Keep                                 |
| gitsigns.nvim, diffview.nvim, lazygit.nvim, git-conflict.nvim                                              | Complementary Git workflows                                                   | Keep                                 |
| nvim-dap, nvim-dap-ui, nvim-dap-virtual-text                                                               | Shared debugging stack                                                        | Keep                                 |
| nvim-dap-go, nvim-dap-python                                                                               | Language debugging adapters                                                   | Keep                                 |
| neotest                                                                                                    | Test orchestration; private consumers/client integration                      | Simplify configuration incrementally |
| neotest-java, neotest-golang, neotest-python                                                               | Test adapters; preserve scope behavior                                        | Keep                                 |
| nvim-nio, FixCursorHold.nvim                                                                               | Dependency roles; verify graph before removal                                 | Keep                                 |
| gopher.nvim, venv-selector.nvim                                                                            | Go helpers and Python environment selection                                   | Keep                                 |
| auto-session, persist-toggle.nvim                                                                          | Sessions and durable preferences                                              | Keep                                 |
| auto-save.nvim                                                                                             | Saving policy interacts with synchronous formatting                           | Simplify configuration               |
| bufferline.nvim, lualine.nvim, which-key.nvim                                                              | Navigation/status/discovery; private patches and root work                    | Keep                                 |
| noice.nvim, nvim-notify, dressing.nvim                                                                     | Different message/prompt responsibilities                                     | Keep                                 |
| indent-blankline.nvim, vim-illuminate                                                                      | Visual context; measure large files                                           | Keep                                 |
| toggleterm.nvim, yanky.nvim, marks.nvim, undotree                                                          | Terminal/history/navigation conveniences                                      | Keep                                 |
| grug-far.nvim, todo-comments.nvim, scratch.nvim                                                            | Replacement, TODOs, scratch workflows                                         | Keep                                 |
| obsidian.nvim, md-render.nvim, leetcode.nvim                                                               | Specialized workflows and external dependencies                               | Keep                                 |
| plenary.nvim, nui.nvim, nvim-web-devicons                                                                  | Reused dependencies                                                           | Keep                                 |
| themery.nvim, tokyonight.nvim                                                                              | Theme persistence and default theme                                           | Keep                                 |
| evergarden, jb.nvim, kanagawa.nvim, nordic.nvim, onenord.nvim, oxocarbon.nvim, poimandres.nvim, vague.nvim | Optional alternative themes; lazy themes are not a demonstrated startup issue | Consider removing unused choices     |

## Leave as is — preservation checkpoints

These checked items record audit recommendations to preserve existing design;
they are not claims of new implementation or exhaustive runtime validation.

- [x] **KEEP-01:** Keep the short, explicit initialization sequence.
- [x] **KEEP-02:** Keep feature-oriented plugin specifications and current top-level
  directories; no wholesale restructuring.
- [x] **KEEP-03:** Keep Conform as the single formatting owner, including autosave.
- [x] **KEEP-04:** Keep central persistent preference ownership.
- [x] **KEEP-05:** Keep compatibility reproductions, revision tracking, and explicit
  patch-removal criteria.
- [x] **KEEP-06:** Preserve project/cwd policy and session workspace boundaries.
- [x] **KEEP-07:** Preserve distinct Oil and Neo-tree workflows unless actual usage
  demonstrates one is unnecessary.
- [x] **KEEP-08:** Keep modern native LSP configuration APIs and maintained server
  definitions; do not hand-copy every server configuration.
- [x] **KEEP-09:** Keep narrow helpers where they isolate real workflows; do not
  merge them solely to reduce file count.
- [x] **KEEP-10:** Preserve Java requirements and read `docs/java/java-workflow.md`
  before modifying Java LSP, scratch, or Neotest integration.
- [x] **KEEP-11:** Preserve standard `h/j/k/l` directions and aligned plugin mappings.
- [x] **KEEP-12:** Keep the distinction between structural tests and interactive
  LSP/debugger acceptance checks.

## Remaining audit coverage

- [ ] **COVER-01:** Read remaining custom helpers and scripts in full; inspect
  interactions beyond the initial sampled paths.
- [ ] **COVER-03:** Verify Ruby linting and formatting, and test client
  detachment and project switching across Java, Python, Go, and Ruby. Ruby
  attachment and class navigation passed.
- [ ] **COVER-04:** Verify a clean install, missing external dependencies, and
  supported upgrade paths. Basic interactive session restoration has passed.
- [ ] **COVER-05:** Review remaining keymap conflicts and cleanup/reload.
  All four Russian-layout cases from the November 17 audit now pass.
  The [E2E coverage ledger](../../doc/inspections/2026-11-17-nvim-e2e-coverage.json)
  identifies workflows with partial or missing checks.
- [ ] **COVER-06:** Measure startup/runtime performance before making speed claims.

## References

- [Compatibility patch registry](../core/compatibility-patches.md)
- [November 17 interactive audit](../../doc/inspections/2026-11-17-nvim-e2e-audit.md)
- [Saved November 17 E2E results](../../doc/inspections/2026-11-17-nvim-e2e-results.json)
- [Prerequisites](../core/prerequisites.md)
- [Plugin map](../core/plugin-map.md)
- [LuaLS settings](https://github.com/LuaLS/lua-language-server/wiki/Settings):
  workspace library path types.
- [Mason LSP configuration](https://github.com/mason-org/mason-lspconfig.nvim):
  automatic enablement of installed servers and restriction options.

## Change log

| Date       | Item                            | Decision / implementation                                                | Commit                   | Validation / limitations                                                                                                                                              |
|------------|---------------------------------|--------------------------------------------------------------------------|--------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 2026-11-10 | Baseline                        | Recorded initial audit; no configuration fixes implemented               | —                        | Static review and checks listed above; comprehensive coverage remains open                                                                                            |
| 2026-11-10 | AUD-01/02/03/04/07/09, COVER-02 | Committed the initial corrections                                        | `7f51333`                | Implementation and structural validation are listed below                                                                                                             |
| 2026-11-17 | AUD-03/04, COVER-03/04/05       | Added interactive evidence                                               | `b9dacf3`                | Java, Python, Go, autosave, and session cases passed. Four Russian-layout checks failed and YAML linting was blocked. See the saved results above.                    |
| 2026-11-24 | COVER-02/04/05                  | Rechecked the standard suite and selected E2E cases                      | `bc2fcdc` + working tree | `make check`, basic autosave, and session restoration passed. All four layout issues reproduced; YAML linting remained blocked.                                       |
| 2026-11-25 | AUD-07                          | Completed the regression entrypoint inventory                            | —                        | Compared all tracked test files with the Makefile, indirect includes, standalone invocations, and E2E runner                                                          |
| 2026-11-25 | AUD-05                          | Verified the standard Markdown linter launcher                           | —                        | With the bundled Node override bypassed in a disposable editor, Mason's launcher used system Node 22.22.1 and nvim-lint published MD025                               |
| 2026-11-25 | COVER-04                        | Isolated the YAML lint failure and verified a repair                     | —                        | The old Mason environment has Python 3.12 packages and launches Python 3.14.4. A forced reinstall of yamllint 1.38.0 in a disposable Mason root restored diagnostics. |
| 2026-11-25 | COVER-04                        | Repaired the installed yamllint environment                              | —                        | Forced a reinstall of yamllint 1.38.0. The core-lint E2E case passed using the live Mason installation.                                                               |
| 2026-11-25 | COVER-05                        | Reran the layout suite                                                   | `8032775`                | All four Russian-layout discrepancies still reproduced in disposable editors.                                                                                         |
| 2026-11-25 | COVER-05                        | Restored Russian-layout line commenting                                  | —                        | The layout-comment E2E case passed with both gcc and псс.                                                                                                             |
| 2026-11-25 | COVER-05                        | Restored Russian-layout word surrounding and Visual inner-word selection | —                        | The surround and Visual-word E2E cases passed. Individual terminal key events also passed in both layouts, with a literal quote for surround.                         |
| 2026-11-25 | COVER-05                        | Restored Russian-layout mark navigation                                  | —                        | Both directions passed with individual terminal key events in both layouts. All four layout cases and the standard suite passed.                                      |
| 2026-11-25 | AUD-01                          | Verified Markdown image failure reporting                                | `5ce830a`                | Unmodified suite passed all eight checks. A forced assertion in a temporary copy printed its message to stderr and exited 1.                                          |
| 2026-11-25 | AUD-02                          | Verified live Neovim API completion                                      | `ae31330`                | In a disposable Lua project, LuaLS supplied `nvim_list_bufs()` to nvim-cmp after indexing. Enter inserted the full call.                                              |
| 2026-11-25 | AUD-03 (Java)                   | Verified exclusive IntelliJ attachment                                   | `04fa27d`                | With JDTLS 1.63.0 installed in an isolated Mason root, IntelliJ indexed a Maven project and was the sole client attached to two Java files.                           |
| 2026-11-25 | AUD-03 (Python)                 | Verified server selection and live refactoring                           | `04fa27d`                | Switched Pyright → BasedPyright → Pyright with diagnostics and a persistent pylsp client. Cross-file rename and the Rope inline action applied edits.                 |
| 2026-11-25 | COVER-04                        | Diagnosed the installed BasedPyright launcher                            | —                        | The Python 3.12 environment runs Python 3.14 and raises an import error. Reinstalling 1.39.7 in an isolated Mason root enabled the switch check.                      |
| 2026-11-25 | AUD-05, COVER-04                | Migrated BasedPyright to npm and removed the Markdown Node override      | —                        | Live Mason receipt uses npm 1.39.7. LSP switching and Markdown MD025 passed with system Node 22.22.1.                                                                 |
| 2026-11-25 | AUD-03 (Python)                 | Removed optional BasedPyright installation and switching                 | `7d4e4c1`                | Pyright diagnostics and virtualenv restart, cross-file rename, Rope inline, and Markdown linting passed with BasedPyright uninstalled.                                |
| 2026-11-25 | AUD-03 (C/C++)                  | Verified host clangd attachment and diagnostics                          | `1a85304`                | One clangd client served C and C++ under the project root, used the build compile database, and cleared both type errors after edits.                                 |
| 2026-11-25 | AUD-03 (TypeScript/JavaScript)  | Verified live ts_ls attachment and diagnostics                           | `d6f4e03`                | One ts_ls client served .ts and .js under the project root. TypeScript diagnostic 2322 cleared after the edit.                                                        |
| 2026-11-25 | AUD-03 (YAML/Helm)              | Verified live attachment and YAML diagnostics                            | `a2043c8`                | yamlls served plain YAML and cleared a syntax diagnostic. helm_ls served chart templates; both served chart metadata and values.                                      |
| 2026-11-25 | AUD-03 (JSON/JSONC)             | Verified live jsonls attachment and diagnostics                          | `a2043c8`                | One jsonls client served both file types. Strict JSON rejected the comment, while JSONC accepted it and reported a missing value.                                     |
| 2026-11-25 | AUD-03 (Bash)                   | Verified live bashls attachment and navigation                           | `a2043c8`                | gd reached a function definition. SC2086 appeared from bashls and nvim-lint, and the Bash LSP copy cleared after quoting the variable.                                |
| 2026-11-25 | AUD-03 (Bash)                   | Removed duplicate ShellCheck diagnostics                                 | —                        | BashLS reported a single SC2086 in Bash and POSIX shell and applied its quick fix. Zsh retained nvim-lint ShellCheck.                                                 |
| 2026-11-25 | AUD-03 (Astro)                  | Verified Astro attachment and diagnostics                                | `a2043c8`                | Astro used the project TypeScript SDK and cleared frontmatter diagnostic 2322 after the edit.                                                                         |
| 2026-11-25 | AUD-03 (Ruby)                   | Verified Ruby LSP attachment and class navigation                        | `a2043c8`                | RVM Ruby 3.2.5 launched Ruby LSP 0.26.11. Glance jumped to the class after selection. Ruby returned two URI spellings for the same location.                          |
| 2026-11-25 | AUD-03                          | Completed live attachment checks for the configured servers              | —                        | Every server in the configured installation list, plus IntelliJ and Ruby LSP, has live attachment evidence.                                                           |

## Completed — 2026-11-10

These entries record the initial implementation and validation in `7f51333`.
Later evidence is in the change log. Pending checks are listed above.

| Item             | Completed change                                                                                             | Validation                                                                        |
|------------------|--------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------|
| AUD-01           | Replaced `io.stderr:write` with the established `nvim_err_writeln` convention in `tests/markdown_images.lua` | Lint passes; 8 Markdown image checks pass                                         |
| AUD-02           | Flattened LuaLS runtime library paths; removed redundant nested lspconfig path                               | String-path and project-settings precedence assertions pass                       |
| AUD-03           | Added JDTLS to Mason activation exclusions, preserving other server activation                               | Exclusion assertion passes; documentation matches policy                          |
| AUD-04           | Corrected notifications/comments/docs to say diagnostic errors; preserved suppression across all namespaces  | Full configuration checks pass; save policy unchanged                             |
| AUD-07 (partial) | Added Markdown image suite to `make check-config`                                                            | Full standard targets pass                                                        |
| AUD-09           | Included caught setup/invocation errors in code-action fallback warnings                                     | Formatting/lint and full regression suite pass; forced-failure check remains open |
| COVER-02         | Ran full applicable standard regression suite after restoring quality gate                                   | `make check` passes                                                               |

## Regression entrypoints

- `make check` runs formatting, linting, and the headless suites listed in
  [Makefile](../../Makefile). `tests/compatibility.lua` includes
  `tests/input_normalizer.lua`.
- `nvim --headless -u NONE -i NONE -l tests/format_cli.lua` exercises real
  formatter subprocesses and needs the built external formatters.
- `nvim --headless -u NONE -l tests/lazygit_unstash.lua` checks stash and
  index behavior in disposable Git repositories.
- `nvim --headless -u NONE -i NONE -l tests/yank_history.lua` checks yank
  history behavior.
- `python3 tests/markdown_scroll.py` runs disposable Neovim TUI scrolling checks.
- [The E2E runner](../../tests/e2e/README.md) dispatches suites from
  `tests/e2e/scenarios.py`, `navigation.py`, and `languages.py`, using
  `harness.py` to start disposable editors and drive them through MCP.

## Initial validation

- Group 1: repository formatter, `make check-format check-lint`, Markdown image
  checks (8), and configuration refinement checks (142) passed. Inspected diff.
- Group 2: repository formatter and full `make check` passed, including installed
  compatibility contracts (151), session workspace checks (32), and all other
  standard targets. Inspected final diff; `git diff --check` passed.
