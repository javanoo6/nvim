# Plugin update regression gaps

Use this checklist to turn manual and exploratory checks into repeatable
regressions. Check off each item when its verification is runnable and produces
a named result. Record the test path and any remaining manual steps.

- The current baseline includes `make check`, 23 saved Neovim MCP scenarios,
  and a separate Kitty visual and keyboard test. [Makefile](../../Makefile) ·
  [E2E harness](../../tests/e2e/README.md)
- Several workflows below passed during the configuration audit or in manual
  testing. Their checkboxes track repeatable regression coverage.
  [Configuration audit](2026-11-10-configuration-audit.md#completed-audit-coverage)

## How agents run the checks

- **GPT-6.2 Sol (`gpt-6.2-sol`) coordinates.** Select the checklist items,
  define the expected results, assign independent test runs, and review the
  results and evidence before marking an item complete.
- **GPT-6.1 Terra (`gpt-6.1-terra`) subagents execute the tests.** Set the model
  explicitly when spawning each subagent. Give it the repository path, the
  checklist item, the test command or workflow, and the expected result. Use
  disposable editors, projects, state, and evidence directories for each run.
- **Each Terra subagent reports** the check name, pass/fail/blocked status,
  the failed assertion or missing prerequisite when applicable, and evidence
  paths. Sol consolidates the results and tracks any needed reruns.

## E2E coverage

### Debugging and test lifecycle

- [ ] **Java DAP.** Launch a Java test through IntelliJ from a temporary project,
  hit a breakpoint, inspect a local, continue, and verify the debug UI closes
  according to the configured preference.
- [ ] **Python DAP.** Launch a test with the project's interpreter, hit a
  breakpoint, and inspect the stopped line and locals.
- [ ] **Debugger stepping.** Step over a known statement and verify that the
  stopped line and local values advance. The existing Go case supplies a
  breakpoint fixture.
- [ ] **Gradle discovery and execution.** Run nearest, file, and package tests
  in a Gradle fixture and assert discovery and result counts. The saved Java
  case uses Maven.
- [ ] **Neotest output and reruns.** Run passing and failing fixtures, open
  individual and aggregate output, rerun failed tests, and verify result counts
  and summary behavior. [Compatibility checks](../core/compatibility-patches.md#neotest-output-limits)

### LSP and completion

- [ ] **Language server smoke cases.** Save the live audit fixtures for LuaLS,
  clangd, TypeScript/JavaScript, YAML/Helm, JSON/JSONC, Bash, Astro, and Ruby.
  For each configured server, assert attachment, then prove a language-specific
  result such as a diagnostic clearing, completion insertion, or navigation.
  [Live language results](2026-11-10-configuration-audit.md#change-log)
- [ ] **Neo-tree rename with LSP edits.** Rename a TypeScript file from Neo-tree
  and verify the file moves and the open importing buffer receives the new path.
- [ ] **Path completion.** Select a path from the completion menu and verify the
  inserted text resolves to the fixture file.
- [ ] **Snippet completion.** Select a snippet from the completion menu and
  verify expansion and placeholder navigation.
- [ ] **Completion and autopairs.** Accept a function completion and verify the
  expected parentheses and cursor position.
- [ ] **IntelliJ editor commands.** Preserve live checks for dependency completion
  and imports, rename, and template creation against an indexed project.
  [IntelliJ compatibility checks](../core/compatibility-patches.md#intellij-client-factory-and-editor-commands)

### Git, search, and editing

- [ ] **Real merge conflict.** Create two commits that conflict, resolve them
  through Diffview and Git Conflict, and verify the final file and Git index.
- [ ] **LazyGit staging.** Stage and unstage a fixture change from the LazyGit UI
  and assert the resulting index and working tree.
- [ ] **Grug Far regex replacement.** Run a regex replacement and verify the
  exact changes on disk, including an untouched control line.
- [ ] **Quicker writeback.** Edit a quickfix entry, write it back, and verify the
  intended source line on disk.
- [ ] **Undotree restore.** Create multiple edit states, select an earlier one,
  and assert the restored buffer contents.
- [ ] **Which-key recovery.** Exercise open, cancel, and timeout across mode
  changes and confirm the leader popup still opens afterward.
  [Which-key compatibility checks](../core/compatibility-patches.md#which-key-trigger-recovery)

### Provisioning and persistence

- [ ] **Fresh Lazy and Mason provisioning.** Turn the audit's fresh Linux XDG
  installation into a repeatable check for plugin pins, parsers, and Mason
  tools. Keep the installation inside disposable directories.
- [ ] **Lockfile upgrade and restore.** Starting from known installed revisions,
  apply a fixture lockfile change, verify the changed revision, then restore the
  baseline and verify the original revision.
- [ ] **Theme persistence.** Select a theme through Themery, start a fresh editor
  with the same private state, and verify the restored theme.

## Headless and standalone checks

- [ ] **Formatter subprocesses.** Include `tests/format_cli.lua` in the update
  run and report missing built formatters as a prerequisite issue.
- [ ] **LazyGit stash recovery.** Include `tests/lazygit_unstash.lua` in the
  update run to verify stash selection and index recovery.
- [ ] **Yank history.** Include `tests/yank_history.lua` in the update run to
  verify history behavior.
- [ ] **Markdown scroll.** Include `tests/markdown_scroll.py` in the update run
  to verify image placement on scroll in a disposable TUI.
- [ ] **Installed compatibility contracts.** Map each local patch to its
  existing headless check and any live workflow it still needs. The revision
  guard currently covers 12 patched plugins. [Compatibility registry](../core/compatibility-patches.md#verified-revisions)
- [ ] **Concurrent preference writes.** Reproduce two editors writing different
  preferences against shared disposable state and verify both changes survive.
- [ ] **Diagnostic suppression.** Verify a global toggle changes the saved
  preference and preserves per-buffer suppression across an off/on cycle.
- [ ] **Oil visibility rejection.** Modify an Oil directory buffer, request a
  visibility change, and verify the saved preference and displayed state agree
  after Oil rejects the change.
- [ ] **Session autosave suspension.** Test what the autosave toggle does after
  an automatic suspension and assert the saved preference and runtime state.
- [ ] **Window options from a plugin window.** Focus a special buffer, toggle a
  durable option, and assert the new saved preference and normal-window state.
- [ ] **Treesitter local disable.** Disable highlighting for a buffer,
  retrigger `FileType`, and verify highlighting stays off.
  [October findings](2026-11-10-configuration-audit.md#open-findings-from-the-october-15-toggle-inspection)

## Update reporting

- [ ] **Coverage map.** Map each configured plugin to the named checks for its
  configured workflows and local compatibility contracts. Record shared
  dependencies under the consumer workflows that exercise them and list manual
  checks explicitly.
- [ ] **Continue after failures.** Collect a result from each headless script,
  standalone test, saved E2E case, and visual check. Record checks that did not
  run. A failure in the current `make check` recipe can stop later scripts.
  [Headless targets](../../Makefile)
- [ ] **Classify E2E failures.** Report missing prerequisites separately from
  workflow timeouts after prerequisites have been verified. The current runner
  assigns both to `blocked`.
  [Result handling](../../tests/e2e/run.py)
- [ ] **Compare baseline and candidate.** Capture the plugin revisions and
  results for the same checks before and after an update. Report new failures,
  pre-existing failures, blocked checks, and evidence paths by check name.

## Manual checks

- [ ] **Physical keyboard and desktop integration.** Check modified keys on the
  real keyboard and desktop session, including Wayland or desktop shortcuts
  where applicable. The visual test already checks native Kitty pixels,
  Mermaid placement during command-line transitions, and virtual X11 key
  delivery in US and Russian layouts.
  [Visual test scope](../../tests/e2e/README.md#visual-and-keyboard-regression)
- [ ] **External account workflows.** Record LeetCode sign-in and submission
  smoke checks separately from disposable automated tests.
