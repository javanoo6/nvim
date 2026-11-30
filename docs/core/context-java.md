# Java Stack: Local Solutions

Part of [session context](session-context.md). IntelliJ LSP, Java scratch, neotest-java, debugging glue.

## Java Stack: Local Solutions

- IntelliJ LSP owns Java; obsolete `nvim-java` / JDTLS runtime helpers and
  plugin spec have been removed. `spring-boot.nvim` is not configured.
  Neotest uses `util.neotest_intellij` with
  neotest-java's discovery/XML result readers; no JDTLS execution path or backend selector.
- Plugin revision: `4e0ec7eda088dbf3e183107867d78cb4a4e31d1b`; server bundle:
  `271.2085.0` (updated 2026-11-27; `263.7084.0` and the expired EAP bundle
  `263.6379.0` are superseded). The new bundle has a different agreement, so acceptance
  of the old EAP agreement (2026-10-10) is no longer forced in config. Upstream
  asks for region, agreement acceptance, and data-sharing preferences and stores
  the answers. `:IntellijLspLicense setup` repeats setup; `:IntellijLspLicense`
  handles activation. The new server reported `StartedUnlicensed` at upgrade;
  no license or trial was activated by the update.
- IntelliJ server JVM options are explicit in `lua/plugins/intellij-lsp.lua`:
  128 MiB initial heap, 1 GiB maximum heap, 512 MiB reserved code cache, G1 GC,
  and the user's diagnostic/system-property options. Crash logs and heap dumps
  resolve to `~/java_error_in_idea_%p.log` and `~/java_error_in_idea.hprof`;
  Lua expands the home directory because JVM arguments do not pass through a
  shell. The plugin supplies these options through `IJ_JAVA_OPTIONS`.
- `gt` opens IntelliJ type hierarchy (subtypes) in attached Java buffers. It is
  buffer-local; other filetypes keep Vim's next-tab behavior.
- Current Java workflows and their limitations are documented in
  [docs/java/java-workflow.md](../java/java-workflow.md).
- `lua/util/java_intellij.lua` wraps the pinned plugin's client factory to merge
  cmp/file-operation capabilities and disable built-in completion after attach.
  The wrapper forwards settled consent as the factory's third argument, and
  an unset `accept_eula` delegates to upstream consent setup. `JavaInfo` reads
  actual stored consent rather than only the config's acceptance flag.
  Upstream `autotrigger=false` alone still enables built-in completion.
- IntelliJ root detection and local workspace attachment skip virtual/non-file
  buffers. Diffview revision and index buffers can still have `filetype=java`
  (and index buffers can have empty `buftype`); searching their `diffview://`
  names previously found cwd's `pom.xml` as root `.` and failed initialization
  on `file://.` while cycling files after `<leader>GM`. Real Java files keep
  normal attachment; upstream retains ownership of decompiled library buffers.
- Java inlay hints override upstream `hints.collapse complex types` to `false`
  through `inlay_hint_settings.jetbrains.java` in `lua/plugins/intellij-lsp.lua`,
  so generic type arguments remain visible (for example, `Map<String, String>`
  instead of `Map<...>`). Hint enablement stays with the repo's `<leader>uh` control.
- Plugin theme, Git, leader keymaps, completion triggers/Enter, signature popup,
  folds, upstream run/debug defaults, and independent format-on-save are disabled
  to preserve repo ownership of those workflows.
- IntelliJ file templates are enabled for new empty Java files: Class, Interface,
  Record, Enum, Annotation, and Exception. The picker derives the package and name
  from the project path; `:IntellijLspFileTemplate` opens it manually for an empty
  attached buffer. Selecting a template creates the file on disk before interpolation.
- Neo-tree `a` -> `SomeClass.java` -> `o` offers that picker after the new empty
  Java buffer has an IntelliJ client. `lua/util/java_file_templates.lua` tracks
  Neo-tree's `file_added` paths and handles buffer entry/late LSP attachment,
  because on-disk creation bypasses upstream's `BufNewFile` template trigger.
  Populated files are ignored; cancellation/reopening does not repeat the picker.
- `:JavaInfo` reports the IntelliJ client/root, JDK, bundle and EULA state.
- `<leader>jr/jd/jc/jl` run/debug/stop/toggle output through
  [lua/util/java_launch.lua](../../lua/util/java_launch.lua).
  The server (bundle 271) builds and runs the program itself over one DAP
  launch; `java_launch` saves the source first, checks workspace readiness,
  uses the source workspace's client, and keeps the output-panel policy
  (ordinary runs open it; debug and Neotest sessions do not). Maven/Gradle
  build output streams into the same panel. Remote attach is unavailable.
- Java tests run on IntelliJ's own test runner: `util.neotest_intellij` asks the
  server for the launch (`intellij.jvm.resolveTestLaunch`), starts it through the
  `intellij_jvm` DAP adapter (`tool = "java"`), and parses the runner's TeamCity
  service messages into Neotest results. Existing nearest/file/package/debug,
  failed-rerun, and sequential mappings remain. Parameterized invocations aggregate
  into their method node. Overloaded test methods and nonstandard source
  layouts remain limitations of this bridge. No JUnit Console jar is needed.
- `<leader>ci/cI` use freshly pulled IntelliJ diagnostic `Import class` fixes;
  ambiguity uses the plugin picker. Bulk imports wait for edits between fixes and
  pause after a cancelled/unanswered picker. Field-usage counters and JDTLS lens glue
  are absent; references use the normal LSP navigation keys.
  References remain on `gR` (Glance).
  The pinned IntelliJ plugin exposes Run/Debug code lenses, not a field-usage
  counter setting. Inspection of server bundle `263.6379.0` found JVM main-entry
  lens providers and no dedicated field-count lens provider; IDE Code Vision
  classes bundled with the server do not establish an exposed LSP feature.
- `JavaRestart` restarts only the owning workspace; `JavaCleanCorruptWorkspaces`
  and `<leader>XC/XJ` clear only its reported index inside its claimed cache slot.
  Restart allows a short graceful stop then forces it if necessary, waits for
  actual exit, and checks ownership before deletion. Other workspaces remain active.
- `JavaBranchRefresh` explicitly reloads the owning workspace. BufEnter/FocusGained
  detect HEAD changes and reload; BufEnter/SessionLoadPost/LspAttach ensure a loaded
  Java buffer reattaches without a duplicate client. Scratch storage remains
  project-local, preferring test sources; dependency completion and run/debug are
  checked. `spring-boot.nvim` relied on unsupported `sts.java.*` commands and is not installed.
- `JavaProjectUpdate` / `<leader>ju` reloads only the workspace owning the current
  buffer, including build-file buffers. Mixed Maven/Gradle roots explicitly use
  Maven on initial import and reload; other roots keep auto-detection.
- IntelliJ follow-up suggestion commands target nvim-cmp, and follow-up rename
  targets the IntelliJ client. LSP completion snippets use LuaSnip; upstream
  SnippetTextEdit live templates use Neovim's native snippet engine.
- Pinned server `263.6379.0` inspection diagnostics have fixed selection limits:
  unused declarations are explicitly disabled, several requested checks are off
  or informational, and a live project-profile override did not affect results.
  Imports/raw types/unchecked calls/self-assignment/constant conditions and
  accidental boolean assignments do report warnings. See `docs/java/java-workflow.md` for diagnostic limits; Lua display settings
  cannot enable checks the server does not emit.
- `JavaInfo` includes progress state and whether initial import finished.
- Conform uses the standalone `intellij-code-formatter` 0.0.7 jar (submodule
  `232b3b9`) for Java, Markdown, HTML/XHTML, XML/XSLT, Python (`.py`/`.pyw`/`.pyi`),
  JSON/JSONC/JSON5, TOML, YAML (`.yaml`/`.yml`, including Helm values), and
  Bash/Zsh. `util.format.standalone_filetypes` owns the routes, availability
  checks, disabled LSP fallback, and the 10-second format-on-save timeout.
  Full-file Java formatting optimizes imports and rearranges members;
  range requests omit both cleanup flags and use Conform's filtered formatting
  edits. The jar is more capable than pinned LSP formatting for these routes;
  the comparison table is in `lua/plugins/formatting.lua`.
- [lua/util/format.lua](../../lua/util/format.lua) checks
  Java/jar availability and disables LSP fallback on standalone routes.
  Formatting does not wait for the IntelliJ language server or project import.
  The explicit style file is this config's `.editorconfig`, restoring the previous
  standalone formatter policy.
- JSON now uses the jar too; Prettier remains for JavaScript/TypeScript.
  Shell formatting uses bundled shfmt; Python formatting requires no interpreter,
  but Python import sorting/removal remain unsupported. Helm templates keep
  their distinct `helm` filetype; only plain YAML values use the YAML formatter.
- Conform LSP requests run inside `nvim_buf_call` for their target because this
  Conform revision builds formatting parameters from the current buffer's URI
  and indentation even when `bufnr` is supplied. Directory writes temporarily
  disable autoformat to avoid duplicate cleanup.
- `:JavaInitProject [dir]` / `<leader>ji` creates a Java 21 Maven or Gradle
  project, opens `Main.java`, and changes cwd to its root. Java scratch files
  remain project-local, preferring test sources; `:ScratchInfo` reports the path.
- Neotest scope, discovery filtering, package/file target resolution, and the
  guarded current-file discovery fallback live in
  [lua/util/neotest_scope.lua](../../lua/util/neotest_scope.lua).
- Activating a Neotest scope never changes global/tab/window cwd or the
  remembered explorer scope. Test targets and process working directories are
  independent of the editor workspace; opening summary or running tests from
  another project does not redirect Neo-tree, Telescope, or session cwd.
- Discovery retains the union of explicitly activated test scopes for the
  session, so activating another project/module does not exclude an earlier
  asynchronous discovery pass. Ignored directories and unactivated siblings
  remain excluded. `SessionLoadPost` clears those remembered scopes.
- Discovery filtering uses Neotest's root-relative directory path as supplied
  (it already includes the directory name). Before any scope is activated, the
  current-buffer fallback yields out of libuv fast callbacks before reading
  buffer APIs, avoiding `E5560` during cold/session-restored discovery.
- Go test-file detection uses the most specific activated scope for its
  GOPATH/GOROOT check, falling back to editor cwd for unactivated paths. This
  keeps an activated GOPATH project discoverable after switching projects,
  while retaining the adapter's guard against unrelated SDK/dependency tests.
- `util.neotest_python` wraps the adapter's public `build_spec` method to capture
  the owning project root and assign both RunSpec and DAP cwd. Unmarked files
  use their directory; an explicit run `cwd` override is honored. A builder
  finishing after another scope activates still launches from its source root.
  Go and IntelliJ Java builders already set their process working directories.
- Neotest run wrappers capture the source buffer/path before opening Neotest UI
  windows, then resolve file/package targets from that captured path. This keeps
  `<leader>tt`, `<leader>tf`, `<leader>tp`, and `<leader>tP` aimed at the test
  file that had focus when the key was pressed, even when split/UI window changes
  leave another buffer visible or current.
- `<leader>tr` and `<leader>td` also capture the source cursor before changing
  Neotest UI (regular runs may open the summary; debug runs close it). They
  resolve the nearest test from that original
  buffer/line instead of relying on Neotest's no-argument `run.run()`, because
  the summary split becomes current before the run starts.
- Regular IntelliJ test runs use DAP with `noDebug = true`. The debugger's
  initialization listener leaves the summary open for these runs, so the
  `test_summary_on_run` preference controls whether it opens.
- The Neotest summary window uses the repo-local opener in
  [lua/util/neotest_summary.lua](../../lua/util/neotest_summary.lua):
  it opens as a right-side vertical split sized to one third of the screen by
  default, or one quarter when the current tab already has two or more vertical
  file-buffer columns.
- `<leader>tt` for Java starts one IntelliJ test-runner launch for the
  current file/class target, not one Neovim-spawned process per test method.
  Method execution order is controlled by JUnit/project settings, but Neotest
  summary results are populated only after the run ends and its service-message
  output is parsed, so `<leader>ts` may update at class/file completion rather
  than after each method.
- `<leader>tq` uses [lua/util/neotest_sequential.lua](../../lua/util/neotest_sequential.lua)
  to collect discovered `test` nodes under the current file and run them one by
  one. It is generic Neotest plumbing, but Java is the main supported use case;
  adapters must support running individual test-node IDs for it to behave well.
- `<leader>tu` repeats the nearest test until failure; `<leader>tn` prompts for
  a maximum number of attempts for the nearest test, stopping early on failure.
  Both share `<leader>tr` discovery through `util.neotest_scope.resolve_nearest`
  and capture the file/cursor before opening any UI. The custom Neotest
  consumer `util.neotest_repeat` receives the client through consumer setup,
  waits for each run, and checks its results before starting another. Repeats
  force integrated execution and disable concurrency; missing results, runner
  errors, and all-skipped runs stop the loop. `<leader>tS` cancels an active loop
  and stops its target, otherwise retaining the interactive stop picker.
