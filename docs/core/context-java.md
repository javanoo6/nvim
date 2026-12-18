# Java Stack and Neotest Scope

Part of [session context](session-context.md). IntelliJ LSP, Java scratch/launch, Neotest scope & bridges. Read [java-workflow.md](../java/java-workflow.md)
before changing Java flows.

## IntelliJ LSP Setup

- IntelliJ LSP owns Java (`lua/plugins/intellij-lsp.lua`, pinned to `5eed6f350653c63ee7acffaf37cd482009865bbb`, server bundle `271.2085.0`). JDTLS, `nvim-java`,
  and `spring-boot.nvim` are not installed.
- Upstream handles region/agreement consent and licensing (`:IntellijLspLicense setup`, `:IntellijLspLicense`). Explicit JVM options (`128m`–`1g` heap, `512m`
  code cache, G1 GC, crash logs under `~/`) are passed via `IJ_JAVA_OPTIONS`.
- [lua/util/java_intellij.lua](../../lua/util/java_intellij.lua) wraps the client factory to merge `blink.cmp` + `lsp-file-operations` capabilities, disable
  built-in LSP completion after attach, forward settled consent, exclude virtual/Diffview buffers from `find_root`, schedule `intellij-lsp.status.reset` when
  called from fast-event `on_exit` callbacks, intercept `initialize` RocksDB WAL corruption errors to clear the logged workspace index cache and restart once,
  clamp `0x1fffffff` end-of-line sentinel lengths in `textDocument/semanticTokens/{full,range}` responses (prevents 100% CPU freeze in Neovim's
  `vim.lsp.semantic_tokens`), route follow-up suggestions to `blink.cmp` and rename to `intellij`, and register `:JavaInfo`.
- Plugin theme, Git, leader keymaps, completion triggers, signature popup, folds, upstream run/debug defaults, and independent format-on-save are disabled. Only
  `:IntellijGitDiff` is registered locally via [lua/util/intellij_git_diff.lua](../../lua/util/intellij_git_diff.lua) (lazy-loaded on command, toggled via
  `<leader>uG`, and closed with `q` in either diff pane while restoring any prior buffer-local `q` on exit).
- `inlay_hint_settings.jetbrains.java` sets `hints.collapse complex types = false` so generic arguments stay visible.
- `gt` opens subtype hierarchy in attached Java buffers (other filetypes keep Vim next-tab).
- New empty Java files offer IntelliJ templates (`:IntellijLspFileTemplate`); [lua/util/java_file_templates.lua](../../lua/util/java_file_templates.lua) bridges
  Neo-tree `a` -> `o` creation.
- Smart imports: `<leader>ci` / `<leader>cI` apply freshly pulled IntelliJ diagnostic `Import class` fixes (bulk waits between edits and pauses on cancel). No
  field-usage counters; use `gR` for references.
- Workspace commands: `:JavaProjectUpdate` / `<leader>ju` (mixed Maven/Gradle roots prefer Maven; also auto-reloads on Git HEAD change),
  `:JavaRestart` (owning workspace only), `:JavaCleanCorruptWorkspaces` / `<leader>XC` (clears owning index cache only).
- `:JavaInitProject [dir]` / `<leader>ji` scaffolds a Java 21 Maven/Gradle project. Java scratch files live project-local (`src/test/java/Scratch.java`,
  fallback `src/main/java/Scratch.java`).
- Server diagnostic selection is fixed by IntelliJ (unused declarations disabled; Lua settings cannot add server checks).

## Java Formatting

- Conform uses the standalone `intellij-code-formatter` 0.0.7 jar (submodule `232b3b9`) with this config's `.editorconfig` for Java, Markdown, HTML/XHTML,
  XML/XSLT, Python, JSON/JSONC/JSON5, TOML, YAML (including Helm values), and Bash/Zsh (`util.format.standalone_filetypes`, LSP fallback disabled, `10000ms`
  save timeout).
- Full-file Java formatting optimizes imports and rearranges members; range formatting omits both cleanup flags.
- Conform LSP requests run inside `nvim_buf_call` for the target buffer.

## Java Launch & Test Runner

- `<leader>jr/jd/jc/jl` run/debug/stop/toggle output via [lua/util/java_launch.lua](../../lua/util/java_launch.lua): saves source, checks readiness, and
  delegates to IntelliJ's server-side build + DAP launch. Ordinary runs (`noDebug = true`) auto-open IntelliJ output; debug and Neotest sessions use the shared
  `nvim-dap-ui` panel. Remote attach is unavailable.
- Java tests use `neotest-java` for discovery only; [lua/util/neotest_intellij.lua](../../lua/util/neotest_intellij.lua) runs IntelliJ's test runner via
  `intellij.jvm.resolveTestLaunch` + `intellij_jvm` DAP. The bridge streams completed test results to Neotest from TeamCity messages and reconciles them
  with the full output at exit. Parameterized invocations aggregate into their method node. No JUnit Console jar is needed.

## Neotest Scope & Runners (Cross-Language)

- [lua/util/neotest_scope.lua](../../lua/util/neotest_scope.lua) owns test scopes, discovery filtering, and target resolution. Activating a test scope never
  changes editor cwd or remembered explorer scope. Activated scopes union for the session and clear on `SessionLoadPost`.
- `util.neotest_python` wraps `build_spec` so Python run/DAP specs keep their owning project root cwd. Go checks the most specific activated scope for
  GOPATH/GOROOT filtering.
- Run wrappers capture source buffer/cursor before opening/closing UI windows so `<leader>tt/tf/tp/tP/tr/td` always target the focused test.
- [lua/util/neotest_summary.lua](../../lua/util/neotest_summary.lua) opens summary right-side (1/3 width, or 1/4 when >= 2 file columns exist).
- `<leader>tu` (repeat until failure) and `<leader>tn` (repeat up to N times) use custom consumer `util.neotest_repeat` (sequential, integrated strategy;
  `<leader>tS` cancels).
