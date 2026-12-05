# Java Workflow

IntelliJ LSP owns Java editing, project import, navigation, and launch metadata.
The active spec is `lua/plugins/intellij-lsp.lua`, pinned to
`4e0ec7eda088dbf3e183107867d78cb4a4e31d1b`. The configured server bundle is
`271.2085.0`; upstream consent screens record agreement acceptance. JDTLS and nvim-java
are not used. neotest-java supplies test discovery only; execution and results come from
IntelliJ's own test runner through the local bridge (see [Java tests](java-test-workflow.md)).

## Setup and health

Use `:JavaInfo` for the owning client, root, JDK, bundle, import progress, and
readiness. `:checkhealth intellij-lsp` checks the installed server.
`NVIM_JAVA_HOME` takes precedence over `JAVA_HOME` for the project JDK; the
server uses its bundled JBR. See [prerequisites](../core/prerequisites.md) and
[macOS setup](../core/macos-setup.md) for platform setup.

The 2026-11-27 update moved the plugin and bundle to `271.2085.0`, which removed the
`intellij.java.resolveLaunch` and `intellij.java.resolveBuildCommand` commands: the server
now builds and runs programs and tests itself, and shares one server between Neovim
instances on a project through `lsp-router`. The 2026-10-30 update replaced expired EAP bundle `263.6379.0`. The newer bundle
has a different agreement, so the previous `accept_eula = true` override is
removed. On first Java startup, choose region, review/accept the agreement, and
choose data sharing in the plugin's screens. Answers are saved by upstream.
`:IntellijLspLicense setup` opens setup again; `:IntellijLspLicense` manages
activation through a JetBrains account, trial, activation code, or license server.
The installed bundle reported `StartedUnlicensed` during the upgrade; the update
does not activate a license or trial. Java features require activation after consent.

Maven and Gradle projects are supported. Roots with both build systems prefer
Maven unless explicitly configured otherwise. Workspace actions target the
client owning the source or build-file buffer, even after changing cwd.

## Editing and navigation

| Key / command                          | Action                                                         |
|----------------------------------------|----------------------------------------------------------------|
| `<leader>ci`                           | Import the symbol at the cursor using current diagnostic fixes |
| `<leader>cI`                           | Apply missing imports serially; prompt for ambiguous choices   |
| `<leader>ca` / `<A-CR>`                | Code actions through actions-preview                           |
| `<leader>cr`                           | Rename a symbol through the owning IntelliJ client             |
| `gR`                                   | References through Glance                                      |
| `gt`                                   | IntelliJ subtype hierarchy in attached Java buffers            |
| `:IntellijLspTypeHierarchy supertypes` | Supertype hierarchy                                            |
| `<leader>uh`                           | Toggle inlay hints                                             |

Command-only actions may have no diff preview. Completion uses blink.cmp and
LuaSnip; IntelliJ SnippetTextEdit templates use Neovim's native snippet engine.
The plugin's built-in completion and global keymaps are disabled. Generic type
arguments remain visible in inlay hints.

New empty Java files offer Class, Interface, Record, Enum, Annotation, or
Exception templates. The project path determines package and name.
`:IntellijLspFileTemplate` opens the picker manually for an empty attached
buffer. Neo-tree `a` then `o` supports this through `util.java_file_templates`;
existing populated files and cancelled prompts do not trigger another picker.
Use symbol rename for class/method/variable changes and Neo-tree for file moves.
Diffview revision/index buffers are excluded from IntelliJ startup and local
workspace attachment. Their virtual paths previously resolved to root `.` and
failed initialization on `file://.` when cycling Java files after `<leader>GM`.
The real source buffers keep normal Java support.
Upstream `:IntellijLspRename` is a separate file-rename feature and is disabled
by the current configuration.

## Projects and scratch files

`:JavaInitProject [dir]` / `<leader>ji` creates a Java 21 Maven or Gradle project,
opens `Main.java`, and changes cwd to the project root. In a nonempty directory,
“Create missing files anyway” preserves existing files. Java scratch files stay
inside that project, preferring `src/test/java/Scratch.java`, then
`src/main/java/Scratch.java`. Outside a recognized project they fall back to the
global scratch directory. `:ScratchInfo` reports the selected paths.

`<leader>ju` / `:JavaProjectUpdate` reloads the owning workspace, including from
its Maven/Gradle build file. `:JavaBranchRefresh` explicitly reloads it after a
branch change. Java buffer/focus events reload after a detected Git HEAD change;
same-HEAD changes require explicit refresh.

`:JavaRestart` restarts only the owning workspace. `<leader>XC`, `<leader>XJ`,
and `:JavaCleanCorruptWorkspaces[!]` clear its index and restart it after checking
ownership and waiting for client exit. Other workspaces and installed bundles
remain. Upstream restart/cache commands have broader scope.

## Formatting

`<leader>cf`, format-on-save, and directory formatting use the standalone
IntelliJ formatter jar through Conform. Full-file Java requests optimize imports
and rearrange members; range requests omit those cleanup flags. The style file
is this Neovim config's `.editorconfig`. Formatting does not wait for LSP import.
Markdown, Python, XML, YAML, and shell also use the jar. `:FormatterInfo` reports
dependencies. Directory formatting is asynchronous and sequential;
`:FormatDirCancel` stops after its current request finishes.

## Run, tests, and limits

See [Java debugging](java-debugging.md), [Java tests](java-test-workflow.md),
and [LeetCode harnesses](java-leetcode-debugging.md).

Remote JVM attach is unavailable. Spring applications use ordinary JVM
launching; Spring-specific tooling (spring-boot.nvim) is not installed or configured. Field-usage counters are
not available; use references instead. Binary navigation can return an API stub
without method bodies when attached dependency sources are absent.

The pinned server's diagnostic selection has limits: unused declarations are
disabled, and several other inspections are disabled or informational. Project
inspection-profile overrides did not change the observed diagnostic selection.
Neovim display settings cannot add checks the server does not emit. No separate
Java Checkstyle/PMD/SpotBugs integration is configured. Use `<leader>xb` for buffer
diagnostics and `<leader>xx` for root diagnostics.

The local test bridge targets conventional Maven/Gradle JUnit projects. Custom
source sets and larger project-specific workflows require separate validation;
see the test guide for its specific limits. Local compatibility contracts live
in [compatibility patches](../core/compatibility-patches.md).
