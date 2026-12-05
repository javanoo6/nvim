# Neovim Config — Plugin Map

> **Purpose:** Complete reference of every plugin and how pieces relate to each other.

---

## Boot sequence

```
init.lua
├── config/options.lua   — vim.opt settings, leader key, sessionoptions
├── config/lazy.lua      — lazy.nvim bootstrap + loads lua/plugins/**
├── config/keymaps.lua   — global keymaps + Treesitter text-object maps
└── config/autocmds.lua  — highlight-on-yank, resize, close-with-q, etc.

lua/util/init.lua        — shared helpers (map, augroup, toggle, get_root,
                           pick, M.icons) used by keymaps + plugins
lua/util/input/          — English/Russian layout definitions, key normalizer,
                           Neovim/which-key/terminal/LazyGit input adapters
```

---

## Plugin categories

### 1. Infrastructure (shared dependencies)

| Plugin                         | Role                            | File                                             |
|--------------------------------|---------------------------------|--------------------------------------------------|
| `folke/lazy.nvim`              | Plugin manager                  | config/lazy.lua                                  |
| `javanoo6/persist-toggle.nvim` | Persistent runtime preferences  | plugins/persist-toggle.lua; util/preferences.lua |
| `nvim-lua/plenary.nvim`        | Lua utilities (async, path, …)  | dep of many                                      |
| `MunifTanjim/nui.nvim`         | UI component library            | dep of neo-tree, noice                           |
| `nvim-tree/nvim-web-devicons`  | File-type icons                 | dep of many                                      |
| `nvim-neotest/nvim-nio`        | Async I/O (Neotest/DAP helpers) | dep                                              |

---

### 2. LSP Stack

```
mason.nvim  ─────────────────────────────────────── package manager
  └── mason-lspconfig.nvim  ── bridges mason ↔ lspconfig
  └── mason-tool-installer.nvim  ── auto-installs: stylua, selene, gopls,
                                    gofumpt, goimports-reviser, golines,
                                    golangci-lint, ruff, prettier, eslint_d,
                                    shellcheck, markdownlint-cli2, yamllint,
                                    delve, LSP servers

nvim-lspconfig  ─────────────────────────────────── LSP config (lsp.lua)
  ├── lazydev.nvim            ── on-demand Neovim/plugin LuaLS types (ft=lua)
  ├── SchemaStore.nvim        ── JSON/YAML schemas for jsonls and yamlls
  ├── cmp-nvim-lsp            ── exposes LSP completions to cmp
  ├── nvim-lsp-file-operations ── rename file → updates LSP imports
  │     └── neo-tree.nvim     ── (tree triggers file ops)
  ├── Glance (glance.lua)     ── preview pane for gd / gR / gy / gI
  ├── actions-preview.nvim    ── code action picker; shows diff previews for edit-backed actions (<leader>ca, <A-CR>)
  ├── aerial.nvim             ── temporary left code outline (<leader>co)
  └── tiny-inline-diagnostic.nvim  ── inline diagnostics with wrapping (<leader>ud toggle)
```

Pyright note:

- `pyright` is configured through `vim.lsp.config("pyright", ...)` using
  the first executable on PATH, then an absolute Mason fallback.
- `mason-lspconfig` excludes `pyright` from automatic activation so the local
  config owns its startup and restart after virtualenv activation.
- `:PyrightInfo` prints the exact command path for the current session.
- A separate `pylsp` client supplies Rope refactoring actions only, configured
  in `util/python_refactoring.lua`. Mason's local `util.mason_registry` package
  override installs `python-lsp-server` and `pylsp-rope` together; all other
  packages use the upstream registry. Pyright restarts leave pylsp running.

**LSP servers auto-installed:** `lua_ls`, `bashls`, `helm_ls`, `jsonls`, `yamlls`, `gopls`, `pyright`, `pylsp`, `ts_ls`
**Ruby LSP:** handled through RVM and the `ruby-lsp` gem, not Mason. Projects can use `.ruby-version`, `.ruby-gemset`, and `.env` `BUNDLE_GEMFILE`.
**Java LSP:** handled separately by IntelliJ LSP — see Java section.

**Key LSP keymaps** (set on LspAttach in lsp.lua):

| Key                     | Action                      |
|-------------------------|-----------------------------|
| `gd`                    | Glance definitions          |
| `gR`                    | Glance references           |
| `gy`                    | Glance type definitions     |
| `gI`                    | Glance implementations      |
| `gD`                    | Native declaration          |
| `K`                     | Hover                       |
| `gK`                    | Signature help              |
| `<leader>ca` / `<A-CR>` | Code action                 |
| `<leader>co`            | Code outline                |
| `<leader>cr`            | Rename                      |
| `<leader>uh`            | Toggle inlay hints          |
| `<leader>uu`            | Toggle reference underline  |
| `<leader>uH`            | Toggle reference background |
| `<leader>lr/li/ll`      | Restart / Info / Log        |
| `<leader>cd`            | Goto definition in vsplit   |

---

### 3. Completion

```
nvim-cmp  (completion.lua)
  ├── LuaSnip                        ── snippet engine
  │     └── friendly-snippets        ── VSCode-style snippet library
  │     └── custom language snippets ── IntelliJ-style `main` snippets for
  │                                     Java, Go, and Python
  ├── cmp_luasnip                    ── LuaSnip → cmp source
  ├── cmp-nvim-lsp                   ── LSP → cmp source
  ├── cmp-nvim-lsp-signature-help    ── signature help source
  ├── cmp-buffer                     ── buffer words source
  ├── cmp-path                       ── filesystem paths source
  ├── cmp-cmdline                    ── cmdline completion (/ ? :)
  └── lspkind.nvim                   ── icons in popup (symbol_text mode)

nvim-autopairs  (coding.lua)
  └── nvim-cmp                       ── integrates: auto-closes pairs on confirm
```

Filetype source policy:

- Markdown/text/gitcommit: path + snippets first, then buffer words.
- Shell/YAML: LSP + path + snippets first, then buffer words.
- Python: LSP + signature help + snippets + path first, then buffer words.
- `cmp-buffer` indexes only the current buffer and visible splits in the current
  tab, excluding special buffers, with limits of 512 KiB per buffer and 1 MiB
  total. Insert completion starts at 4 characters; search completion starts at 1.

**Completion keymaps:**

| Key                 | Action                    |
|---------------------|---------------------------|
| `<C-n>` / `<C-p>`   | Next / prev item          |
| `<Tab>` / `<S-Tab>` | Next item or jump snippet |
| `<CR>`              | Confirm                   |
| `<C-Space>`         | Trigger completion        |
| `<C-e>`             | Abort                     |
| `<C-b>` / `<C-f>`   | Scroll docs               |

**Custom snippet triggers:**

| Filetype | Trigger | Expansion                                                          |
|----------|---------|--------------------------------------------------------------------|
| `java`   | `main`  | `class Scratch { public static void main(String[] args) { ... } }` |
| `go`     | `main`  | `func main() { ... }`                                              |
| `python` | `main`  | `if __name__ == "__main__": main()`                                |

---

### 4. Treesitter

```
nvim-treesitter  (treesitter.lua)  — highlight, indent, incremental selection
  ├── nvim-treesitter-textobjects  — af/if (function), ac/ic (class),
  │                                  aa/ia (param), al/il (loop), ai/ii (cond)
  │                                  Keymaps live in config/keymaps.lua
  │                                  Markdown/YAML keep stock indentexpr
  ├── rainbow-delimiters.nvim      — colorized bracket pairs
  └── nvim-treesitter-context      — sticky enclosing class/function header (<leader>uc toggle, [C jump)

nvim-treehopper  (motion.lua)
  └── nvim-treesitter              — `m` in v/o to pick treesitter node
```

**Configured grammar installation targets:** bash, c, css, go, gomod, gowork, gotmpl, helm, html, java, javascript, json, lua, markdown, markdown_inline,
python, query, ruby, sql,
toml,
tsx, typescript, vim, vimdoc, yaml, xml, groovy, kotlin

`markdown_inline` is explicit so startup requests it even when `markdown` is
already installed. It supplies injected inline emphasis, code, and link captures.

**Incremental selection:** `<CR>` or `<A-o>` starts from normal mode; `<CR>`, `<Tab>`, or `<A-o>` expands in visual mode; `<S-Tab>` or `<A-i>` shrinks; `<BS>`
moves to the next sibling node.

Activation maps filetypes to parser languages, including shell/JSX/TSX aliases
and Helm values. Markdown/YAML variants keep stock indentation.

---

### 5. Formatting & Linting

```
conform.nvim  (formatting.lua)
  — format on save (BufWritePre), also <leader>cf
  — <leader>cF formats the current buffer's directory recursively; if no file-backed buffer exists, it prompts for a directory
  — directory formatting is asynchronous and sequential; :FormatDirCancel stops after the current request
  — modified buffers are skipped; stale async results are rejected
  — :FormatterInfo reports formatter dependencies, jar availability, and style path
  — directory formatting implementation lives in util/format_dir.lua and uses fd/fdfind with explicit skip patterns
  — auto-formatting enabled by default (disable with :FormatDisable)
  — format-on-save warns once per unchanged error state when skipped due to LSP errors
  — format-on-save uses 10000ms for IntelliJ-backed filetypes and Ruby/RuboCop, 500ms otherwise
  Formatters by filetype:
    lua        → stylua
    go         → gofumpt → goimports-reviser → golines
    python     → standalone IntelliJ formatter jar
    ruby       → rubocop_rvm
    json/jsonc/json5/toml → standalone IntelliJ formatter jar
    javascript/typescript/javascriptreact/typescriptreact → prettier
    java/markdown/html/xhtml/xml/xslt/yaml/yaml.helm-values/sh/zsh → standalone IntelliJ formatter jar
  Note: Go skips format-on-save (done via LSP/manual); format-on-save skips files with LSP errors

nvim-lint  (linting.lua)
  — lints immediately on BufWritePost and debounced on BufReadPost
    zsh        → shellcheck
    go          → golangcilint
    javascript/typescript/javascriptreact/typescriptreact → eslint_d
    lua         → selene
    markdown    → markdownlint-cli2
    python      → ruff
    ruby        → ruby -w -c through RVM Ruby 3.2.5
    yaml        → yamllint
  — missing linter executables are skipped instead of erroring on buffer open
  — Selene runs from the config root so `selene.toml` + `vim.yml` are applied
  — markdownlint-cli2 uses Node.js from Neovim's PATH
```

BashLS runs ShellCheck for Bash and POSIX shell buffers and provides its quick fixes.

python-venv.lua
venv-selector.nvim
— activates Python envs per project and propagates them to terminals/LSP/DAP
— loads `${project_root}/.env` into Neovim's environment on venv activation
— extra managed-env search under `~/.local/share/nvim/python-venvs`
— pins `fd_binary_name` to the resolved `fd`/`fdfind` executable path so
discovery does not depend on the shell `PATH` that launched Neovim
— user commands:
:PythonVenvSelect
:PythonVenvCreate [name] [python]
:PythonVenvRecreate [name] [python]
:PythonVenvInstall [pip args]
— keymaps:
<leader>ps select env
<leader>pc create env
<leader>pr recreate env
<leader>pi install default deps
<leader>pI prompt for custom pip install args

---

Ruby formatting note:

- `rubocop_rvm` runs through the same RVM/project-root helper as Ruby LSP and
  linting.
- Projects with a Gemfile use `bundle exec rubocop -x --force-exclusion`;
  standalone Ruby files use `rubocop -x --force-exclusion`.
- RuboCop is expected from the project bundle or selected RVM Ruby, not Mason.

### 6. UI

```
colorschemes.lua
  ├── tokyonight.nvim   ── ACTIVE (night style, loads eagerly, priority 1000)
  ├── kanagawa.nvim     ── lazy
  ├── jb.nvim           ── lazy (JetBrains theme)
  ├── oxocarbon.nvim    ── lazy
  ├── nordic.nvim       ── lazy
  ├── vague.nvim        ── lazy
  ├── onenord.nvim      ── lazy
  ├── evergarden        ── lazy
  ├── poimandres.nvim   ── lazy
  └── themery.nvim      ── switcher UI  →  <leader>ut

ui.lua
  ├── lualine.nvim      ── statusline (mode, branch, visible diagnostic/diff labels, root basename, clock)
  ├── bufferline.nvim   ── buffer tabs, LSP diagnostics badges
  │                        <S-h>/<S-l> cycle buffers, <leader>b* manage buffers
  ├── snacks.nvim       ── indent guides, notifications (<leader>uN), floating terminal (<A-a>/<A-c>),
  │                        vim.ui.select / vim.ui.input, and Neo-tree image preview
  ├── which-key.nvim    ── key-binding popup (groups defined here)
  │                        Diffview close refreshes triggers through util/which_key_refresh.lua
  ├── vim-illuminate    ── highlights references for symbol under cursor
                           Reference style is managed in util/init.lua and
                           reapplied from autocmds.lua
  └── nvim-highlight-colors ── inline hex / CSS / Tailwind color previews

noice.nvim  (noice.lua)
  ├── nui.nvim          ── UI components
  └── snacks.nvim       ── notification backend
  Overrides: cmdline UI, messages, LSP markdown rendering
  Note: hover/signature disabled (conflicts with inlay hints)
```

---

### 7. Navigation & Editor

```
editor.lua
  ├── oil.nvim                ── buffer-based file manager (rename/move/copy by editing text)
  │     — `-` open parent dir, `<leader>o` open cwd
  │     — edit filenames like a buffer, `:w` to apply; `g.` toggle hidden
  │
  ├── telescope.nvim          ── fuzzy finder (cwd on <leader><space>/<leader>ff/<leader>fg, root on <leader>fF/<leader>fG)
  │                              grep defaults to literal matching; regex grep is explicit on <leader>f/ and <leader>f?
  │                              ignored-file literal grep is explicit on <leader>fi and <leader>fI
  │     └── telescope-fzf-native.nvim  ── faster sorter (requires make)
  │
  ├── scratch.nvim            ── persistent scratch files under `<leader>f`
  │     — `<leader>fs` new scratch, `<leader>fS` open scratch
  │     — `:ScratchInfo` reports global and Java project-local scratch paths
  │     — `<leader>fN` create named scratch, files stored in stdpath("state")/scratch
  │     — Java is special-cased to open project-local `Scratch.java` inside
  │       Maven/Gradle source roots when available
  │
  ├── neo-tree.nvim           ── file explorer (<leader>e cwd, <leader>E root)
  │     ├── native preview mode  ── `P` float preview, `l` focus, `<C-d>`/`<C-u>` scroll
  │     ├── nvim-window-picker  ── `s` in tree = pick window to open file in
  │     ├── open mappings reveal current file by default; `<leader>ue` toggles that session-local behavior
  │     ├── `Y` copies absolute path with unnamed-register fallback when clipboard is unavailable
  │     └── nvim-lsp-file-operations  ── rename updates imports
  │
  ├── lazygit.nvim            ── LazyGit TUI  →  <leader>Gg / <A-g>
  │     ├── loads `~/.config/lazygit/config.yml` + repo `lazygit/config.yml`
  │     ├── `F` anywhere      ── fetch menu (all, prune, selected remote)
  │     ├── `U` anywhere      ── pull menu (`--rebase`, autostash, ff-only)
  │     └── `X` localBranches ── delete branches with gone upstream
  │
  └── harpoon                 ── file/workspace bookmarks  →  <leader>ha add, <leader>hh menu
                                            <leader>hm manual dirs, <leader>h1-4 jump to slot

motion.lua
  ├── flash.nvim              ── jump by label: s (jump), S (treesitter), r/R (remote)
  ├── nvim-spider             ── w/e/b respect camelCase/PascalCase
  └── nvim-treehopper         ── `m` pick treesitter node in o/v modes

glance.lua
  └── glance.nvim             ── split preview for LSP defs/refs (triggered by gd/gR/gy/gI)
                                  use_trouble_qf = true  →  sends to Trouble

aerial.lua
  └── aerial.nvim             ── left-side code outline using LSP/Treesitter
                                  <leader>co toggles, jump closes the outline
```

---

### 8. Git

```
git.lua
  ├── gitsigns.nvim       ── hunk signs, blame, diff, stage/reset
  │                          Keymaps: ]h/[h, <leader>Gh* (buffer-local)
  ├── util/live_hunks.lua ── right-side live unstaged hunk view, Gitsigns data only
  │                          Keymaps: <leader>ug, commands: :LiveHunks*
  ├── diffview.nvim       ── full diff viewer + file history + 3-way merge view
  │                          Keymaps in keymaps.lua: <leader>GD/GF/GH/GL/Gm/GM
  └── git-conflict.nvim   ── inline conflict resolution (auto-activates on conflict markers)
                             <leader>Co/Ct/Cb/C0 pick ours/theirs/both/none,
                             ]x/[x navigate
     util/conflict_markers.lua ── :GitConflictMarkers / <leader>GC finds
                                  accidentally committed marker lines
```

**Gitsigns keymaps:**

| Key                   | Action                                |
|-----------------------|---------------------------------------|
| `]h` / `[h`           | Next / prev hunk                      |
| `]H` / `[H`           | Next / prev staged hunk               |
| `<leader>Ghs/Ghr`     | Stage / reset hunk                    |
| `<leader>GhS/GhR`     | Stage / reset buffer                  |
| `<leader>Ghu`         | Undo stage                            |
| `<leader>Ghp`         | Preview hunk                          |
| `<leader>Ghb/GhB/GhF` | Blame line / toggle / file            |
| `<leader>Ghd`         | Diff this                             |
| `<leader>Ghw/Ghl/Ghv` | Word diff / line hl / deleted toggles |

**Live hunks view:**

| Key                 | Action                              |
|---------------------|-------------------------------------|
| `<leader>ug`        | Toggle right-side live hunks view   |
| `:LiveHunksRefresh` | Refresh the current live hunks view |
| `:LiveHunksClose`   | Close the current live hunks view   |

**Diffview keymaps** (keymaps.lua):

| Key          | Action                           |
|--------------|----------------------------------|
| `<leader>GD` | DiffviewOpen (repo diff)         |
| `<leader>GF` | File history                     |
| `<leader>GH` | Repo history                     |
| `<leader>GL` | Line/range history               |
| `<leader>Gt` | Open `git mergetool`             |
| `<leader>GC` | Find markers and open merge view |
| `<leader>Cm` | Merge current buffer markers     |
| `<leader>GQ` | Finish `git mergetool`           |
| `<leader>GA` | Abort `git mergetool`            |
| `<leader>Gb` | Diff vs branch/ref               |
| `<leader>Gm` | Diff vs main/master              |
| `<leader>GM` | Diff vs origin/main              |
| `<leader>Gq` | Close Git diff/merge view        |

Keep these mappings only in `lua/config/keymaps.lua`. Duplicating the same lhs in a lazy.nvim plugin `keys` list can make lazy.nvim delete the real mapping on
first use.

---

### 9. Debugging (DAP)

```
dap.lua
  nvim-dap  ── core debugger
    ├── nvim-dap-ui          ── shared Stack sidebar + bottom Locals/Console views
    │                            <leader>du toggle, <leader>dU keep open, <leader>de eval
    │                            local lifecycle wrapper: util/debug_ui.lua
    ├── nvim-dap-virtual-text ── inline variable values (masks secrets)
    ├── nvim-dap-go           ── Go adapter (delve)  →  <leader>dgt, <leader>dgl
    └── nvim-dap-python       ── Python adapter

Java DAP uses IntelliJ: util/java_launch.lua saves/builds, resolves launches, and starts the owning workspace adapter. util/debug_ui.lua configures nvim-dap-ui for all adapters.
```

**DAP keymaps** (`<leader>d*`): b/B breakpoint, c continue, C run-to-cursor, f focus current frame, g goto line without executing, i step-into, j down stack
frame, k up stack frame, l run last, O step-over, o step-out, p pause, r switch Locals/Console, s session, t terminate, w widgets, u UI, U keep UI open on exit,
e eval, gt debug
Go test, gl debug last Go test

---

### 10. Testing

```
neotest.lua
  neotest
    ├── neotest-java    ── discovery only; util/neotest_intellij runs IntelliJ's test runner over DAP
    ├── neotest-golang  ── Go test runner; gotestsum v1.13.0 pinned by checked build hook
    └── neotest-python  ── Python test runner
  util/neotest_scope.lua ── scoped discovery + file/package targets; preserves editor cwd
  util/neotest_python.lua ── owning-project process/DAP cwd, independent of editor cwd
```

**Neotest keymaps** (`<leader>t*`): tt run file, tT run all, tr nearest, td debug nearest, tp run package, tP debug package, tq run file tests sequentially,
tl last, tu repeat nearest until failure, tn repeat nearest up to N times or failure, tL debug last, tf debug file, tD debug all, ta attach, tF run failed, ts
summary, to output, tO output panel, tc clear output panel, tS stop
(interactive), tw watch

---

### 11. Java

- `lua/plugins/intellij-lsp.lua` loads the pinned JetBrains plugin at startup.
- `lua/util/java_intellij.lua` merges cmp/file-operation capabilities, suppresses
  built-in completion, disables JDTLS, and registers `JavaInfo`.
- The obsolete `nvim-java` spec is removed. `neotest-java` supplies discovery;
  `util/neotest_intellij.lua` owns test launch, run, debug, and result parsing.
- `gt` opens type hierarchy subtypes in IntelliJ-attached Java buffers.
- New empty Java files offer IntelliJ templates; `:IntellijLspFileTemplate`
  opens the picker manually for an empty attached buffer.
  Neo-tree `a` then `o` is integrated through `util/java_file_templates.lua`.
- Java symbol rename targets `intellij`; lualine tracks that client.
- `JavaInitProject` / `<leader>ji` still create Maven/Gradle projects.
- App/test run and debug use IntelliJ's JVM adapter and panel. Remote attach
  is unavailable.
- Smart imports use diagnostic fixes; `util/java_workspace.lua` owns scoped
  restart/index clearing, branch refresh, and reattachment. Field counters and
  JDTLS code-lens glue are retired; spring-boot.nvim is not installed.
- `JavaProjectUpdate` / `<leader>ju` reloads the current IntelliJ workspace;
  build-file buffers resolve their owning client, and mixed roots prefer Maven.
- Completion suggestion/rename extensions use the repo's cmp and IntelliJ client.
- Conform uses the standalone IntelliJ jar for Java formatting/import optimization/
  rearrangement and Markdown/XML/Python/YAML/shell formatting.
- [Current Java workflow](../java/java-workflow.md).

---

### 12. Go

```
go-extras.lua
  gopher.nvim  ── Go struct tag helpers, iferr
    ├── plenary.nvim
    └── nvim-treesitter

go keymaps:
  <leader>gsj/gsy/gsd  — Add JSON/YAML/DB struct tags
  <leader>gie          — Add if err != nil block

keymaps.lua (global Go):
  <leader>gr/gR  — go run . / go run %
  <leader>gb     — go build .
  <leader>gt     — go test ./...

LSP (lsp.lua):  gopls with staticcheck, gofumpt, inlay hints, usePlaceholders
Formatting:     gofumpt → goimports-reviser → golines (120 char)
Linting:        golangcilint
```

---

### 13. Coding utilities

```
coding.lua
  ├── Comment.nvim    ── gc / gcc line comments, gb / gbc block comments
  │     └── nvim-ts-context-commentstring  ── context-aware commentstring (JSX, HTML embeds, etc.)
  ├── mini.surround   ── gsa/gsd/gsr/gsf add/delete/replace/find surrounding
  ├── mini.ai         ── block/tag/quote/bracket objects + next/previous variants
  │                      direct af/if/ac/ic belong to nvim-treesitter-textobjects
  │                      f/c specs retain anf/alf/inf/ilf and class equivalents
  ├── yanky.nvim      ── yank history ring (p/P yanky-aware, <C-p>/<C-n> cycle)
                          <C-CR>/<leader>Hy open Telescope yank history
                          <C-A-CR> opens built-in ring history
  ├── nvim-ts-autotag ── auto-close & auto-rename HTML/JSX/TSX/Astro/XML tags
  └── treesj          ── Treesitter split/join (<leader>cj toggle, <leader>cJ recursive)

editor.lua
  └── better-escape.nvim  ── smarter <Esc> handling in insert mode
```

---

### 14. Notes / Markdown

`markdown.lua` adds `delphinus/md-render.nvim`, lazy-loaded on `:MdRender` or
its mappings: `<leader>mt` source/render toggle in the current window,
`<leader>ms` vertical source/render split toggle, `<leader>mp` floating preview,
and `<leader>md` upstream demo. `<leader>mmw+/-` and `<leader>mmh+/-`
adjust persisted Mermaid width/height limits. It renders Mermaid images locally using
`mmdc` and a Kitty graphics compatible terminal. Scaled headings are disabled;
experimental automatic source/render switching is left off.

```
obsidian.lua
  obsidian.nvim  ── Obsidian vault integration (lazy, ft=markdown)
    └── plenary.nvim
    Uses Telescope as picker
    Vault path: ~/Obsidian (resolved from the current user's home)
    URLs: vim.ui.open (native macOS open / Linux opener)
    Keymaps: <leader>On new, <leader>Oo open, <leader>Of find,
             <leader>Os search, <leader>Ob backlinks, <leader>Ol links,
             <leader>Ot tags, <leader>Od dailies, <leader>Or rename,
             <leader>Op paste image, <leader>Oc toggle checkbox

after/ftplugin/markdown.lua  ── local markdown settings + filetype-change cleanup
  ── wrap, spell, linebreak; j/k use the global wrapped-line maps
  ── <CR> follows heading links; Obsidian replaces it inside its vault
```

---

### 15. Session & Workspace

```
sessions.lua
  auto-session  ── auto save/restore on open/close
                   auto-save also when launched with file args
                   stops LSP clients before non-startup restores
                   <leader>Ss/Sr/Sd/Sf/Sa (Sa toggles persistent session auto-save)

projects.lua
  project.nvim  ── manual root detection + recent-project history
                   <leader>fp opens Telescope projects

util/frequent_roots.lua
  frequent roots  ── custom helper for manually managed dirs
                    legacy project/history JSON fields preserved as opaque data
                    <leader>hm manage manual dirs (add/remove/list)

snacks.nvim (ui.lua)
  snacks.terminal  ── floating terminal, <A-a> toggle, <A-c> hide

overseer.lua
  overseer.nvim    ── async build/task runner (<leader>Tr run, <leader>Tt toggle, <leader>Ta action, <leader>Ts shell)
```

---

### 16. LeetCode

```
leetcode.lua
  leetcode.nvim  ── LeetCode integration (lazy, cmd=Leet*)
  util/leetcode_roadmap.lua ── DSA roadmap topic/difficulty picker
    ├── nvim-lua/plenary.nvim
    ├── nvim-treesitter/nvim-treesitter
    ├── nvim-telescope/telescope.nvim
    ├── MunifTanjim/nui.nvim
    └── nvim-tree/nvim-web-devicons
    Keymaps: <leader>Ll menu, <leader>Lr run, <leader>Ls submit,
             <leader>Ld daily, <leader>Ln random, <leader>Lc console,
             <leader>Li info, <leader>Lt tabs, <leader>Le/<leader>Lm/<leader>Lh
             difficulty lists, <leader>LR DSA roadmap, <leader>LU update cookies
```

---

### 17. Diagnostics & Quickfix

```
trouble.lua
  trouble.nvim  ── better diagnostics/qf UI
    └── nvim-web-devicons
    Keymaps: <leader>xx root diag, <leader>xc cwd diag,
             <leader>xb buffer diag, <leader>cs symbols,
             <leader>cl call hierarchy, <leader>cu usages/refs,
             <leader>XL loclist, <leader>XQ quickfix
             ]q / [q next/prev trouble item

quicker.lua
  quicker.nvim  ── editable quickfix list  →  <leader>Xq
                   > / < expand/collapse context

keymaps.lua (diagnostic):
  [d / ]d  — prev/next diagnostic
  <leader>xd  — line diagnostics float
  <leader>xl  — diagnostics to loclist
  <leader>ud  — toggle tiny-inline-diagnostic on/off
  <leader>uD  — enable/disable all diagnostics entirely
  <leader>ug  — toggle right-side live hunks view for the current git file
  <leader>ui  — open UiInspect report for current cursor position
  <leader>uT  — toggle Treesitter highlighting for current buffer
  <leader>uI  — toggle vim-illuminate references for current buffer
  <leader>uu  — toggle reference underline
  <leader>uH  — toggle reference background
  <leader>ci  — Java: import symbol at cursor; prompt if ambiguous
  <leader>cI  — Java: auto-import unambiguous diagnostics; prompt if ambiguous
```

---

Quality gate:
Makefile ── `make check` runs Mason `stylua --check` + `selene` + isolated regressions
tests/config_refinement.lua ── `make check-config`, installed plugins, no installs/LSPs
tests/neotest_scope.lua ── cwd preservation, discovery across projects, session restore,
async Python spec ownership; no test processes/LSPs
selene.toml / vim.yml ── local Selene config and minimal Neovim std

UI inspection:
util/ui_debug.lua ── :UiInspect, :UiToggleTreesitter, :UiToggleIlluminate
Reports `vim.inspect_pos()`, Treesitter captures,
parser state, diagnostics, conceal, colorscheme, and
related debug commands.

---

### 18. Misc utilities

```
todo-comments.lua
  todo-comments.nvim  ── highlight TODO/FIXME/NOTE/HACK/WARN/PERF/TEST
    └── plenary.nvim
    ]t / [t  — next/prev todo
    <leader>Xt/XT  — open in Trouble
    <leader>st  — search via Telescope

grug-far.lua
  grug-far.nvim  ── panel-based search & replace (ripgrep, fixed-strings by default)
    <leader>rg  — open (current file) / visual selection
    <leader>rG  — open (all files), fixed-strings mode
    <leader>rR  — open (all files), regex mode
    <leader>rw  — replace word under cursor

undotree.lua
  undotree  ── visual undo history tree  →  <leader>U

marks.lua
  marks.nvim  ── persistent marks with guttersigns, m] / m[ nav

auto-save.lua
  auto-save.nvim  ── auto-save enabled by default (<leader>ua toggle)
    — writes normal file buffers even when LSP errors exist
    — triggers conform format before save when format-on-save allows it
```

---

## Plugin dependency graph (condensed)

```
lazy.nvim
├── CORE DEPS (reused everywhere)
│   ├── plenary.nvim
│   ├── nui.nvim
│   └── nvim-web-devicons
│
├── LSP STACK
│   ├── mason.nvim
│   │   ├── mason-lspconfig.nvim
│   │   └── mason-tool-installer.nvim
│   ├── nvim-lspconfig
│   │   └── nvim-lsp-file-operations → neo-tree
│   ├── glance.nvim
│   ├── actions-preview.nvim
│   ├── aerial.nvim
│   └── tiny-inline-diagnostic.nvim
│
├── COMPLETION
│   └── nvim-cmp
│       ├── LuaSnip → friendly-snippets
│       ├── cmp-nvim-lsp ←── also used by nvim-lspconfig
│       ├── cmp-{buffer,path,cmdline,luasnip,signature-help}
│       └── lspkind.nvim
│
├── TREESITTER
│   └── nvim-treesitter
│       ├── nvim-treesitter-textobjects
│       ├── rainbow-delimiters.nvim
│       ├── nvim-treehopper  (motion.lua)
│       └── gopher.nvim  (go-extras.lua)
│
├── UI LAYER
│   ├── tokyonight.nvim (active) + 8 lazy colorschemes → themery.nvim
│   ├── lualine.nvim
│   ├── bufferline.nvim
│   ├── indent-blankline.nvim
│   ├── nvim-notify ←── also used by noice
│   ├── snacks.nvim (ui.input + picker.ui_select)
│   ├── which-key.nvim
│   ├── vim-illuminate
│   └── noice.nvim → nui.nvim + nvim-notify
│
├── NAVIGATION
│   ├── oil.nvim → nvim-web-devicons
│   ├── telescope.nvim → telescope-fzf-native
│   │   ├── project.nvim (projects.lua)
│   │   └── obsidian.nvim (uses telescope as picker)
│   ├── neo-tree.nvim → nvim-window-picker + native file preview
│   ├── harpoon
│   ├── flash.nvim
│   └── nvim-spider
│
├── GIT
│   ├── gitsigns.nvim
│   ├── diffview.nvim
│   ├── lazygit.nvim
│   └── git-conflict.nvim
│
├── DEBUGGING
│   └── nvim-dap
│       ├── nvim-dap-ui → shared UI
│       ├── nvim-dap-virtual-text
│       ├── nvim-dap-go
│       └── nvim-dap-python
│
├── TESTING
│   └── neotest
│       ├── neotest-java
│       ├── neotest-golang
│       └── neotest-python
│
├── LEETCODE
│   └── leetcode.nvim → plenary + treesitter + telescope + nui + devicons
│
├── LANGUAGE-SPECIFIC
│   ├── intellij-lsp.nvim (Java / IntelliJ server)
│   └── gopher.nvim (Go extras)
│
├── CODING HELPERS
│   ├── Comment.nvim → nvim-ts-context-commentstring
│   ├── mini.surround
│   ├── mini.ai → nvim-treesitter
│   ├── yanky.nvim
│   └── nvim-autopairs → nvim-cmp
│
└── MISC
    ├── auto-session
    ├── toggleterm.nvim
    ├── todo-comments.nvim
    ├── grug-far.nvim
    ├── trouble.nvim
    ├── quicker.nvim
    ├── undotree
    ├── marks.nvim
    ├── auto-save.nvim
    ├── better-escape.nvim
    └── obsidian.nvim
```

---

## Key-group cheat sheet (which-key groups)

| Prefix            | Group          | Main plugins involved                                                                                  |
|-------------------|----------------|--------------------------------------------------------------------------------------------------------|
| `<leader>b`       | buffer         | bufferline                                                                                             |
| `<leader>c`       | code           | LSP, conform, trouble, aerial                                                                          |
| `<leader>d`       | debug          | nvim-dap                                                                                               |
| `<leader>dg`      | debug go       | nvim-dap-go                                                                                            |
| `<leader>e/E`     | explorer       | neo-tree                                                                                               |
| `-` / `<leader>o` | oil            | oil.nvim                                                                                               |
| `<leader>f`       | file/find      | telescope, scratch                                                                                     |
| `<leader>g`       | go             | gopls, gopher                                                                                          |
| `<leader>gi`      | go insert      | gopher                                                                                                 |
| `<leader>gs`      | go struct tags | gopher                                                                                                 |
| `<leader>G`       | git            | gitsigns, diffview, lazygit                                                                            |
| `<leader>Gh`      | hunks          | gitsigns                                                                                               |
| `<leader>h`       | harpoon/dirs   | harpoon                                                                                                |
| `<leader>j`       | java           | IntelliJ LSP, local Java helpers                                                                       |
| `<leader>L`       | leetcode       | leetcode.nvim                                                                                          |
| `<leader>l`       | lsp            | nvim-lspconfig                                                                                         |
| `<leader>O`       | obsidian       | obsidian.nvim                                                                                          |
| `<leader>p`       | python         | venv-selector.nvim, repo-local python venv commands                                                    |
| `<leader>P`       | plugins        | lazy                                                                                                   |
| `<leader>q`       | quit/session   | auto-session                                                                                           |
| `<leader>r`       | replace        | grug-far                                                                                               |
| `<leader>s`       | search         | telescope, todo-comments                                                                               |
| `<leader>S`       | sessions       | auto-session                                                                                           |
| `<leader>t`       | test/theme     | neotest (theme picker is <leader>ut)                                                                   |
| `<leader>T`       | tasks          | overseer.nvim                                                                                          |
| `<leader>u`       | ui             | toggles (spell, wrap, numbers, fold, diagnostics, inlay hints, reference style, live hunks, auto-save) |
| `<leader>w`       | windows        | splits                                                                                                 |
| `<leader>x`       | diagnostics    | trouble                                                                                                |
| `<leader>X`       | lists/maint    | trouble, quicker, todo-comments                                                                        |
| `<leader><tab>`   | tabs           | vim tabs                                                                                               |
| `g`               | goto/misc      | LSP, glance, splits                                                                                    |
| `gc`              | comment        | Comment.nvim                                                                                           |
| `gs`              | surround       | mini.surround                                                                                          |

---

## Notes & known issues

- **Java LSP:** IntelliJ owns Java; JDTLS is disabled and
  excluded from Mason auto-enable.
- **Java code actions:** `<leader>ca` / `<A-CR>` still use `actions-preview.nvim`;
  command-only actions may have no diff preview.
- **Auto-save:** Enabled by default through `persist-toggle`; saved preferences override that default. Toggle with `<leader>ua`. Writes normal file buffers even
  when LSP errors exist; Conform still skips
  format-on-save when errors exist.
- **Reference style:** Underline is enabled by default, reference background is disabled by default. Toggle them with `<leader>uu` and `<leader>uH`.
- **Go format on save:** Skipped in `conform.format_on_save` for Go — formatting is done manually or via gopls.
- **noice hover/signature:** Disabled to avoid conflicts with inlay hints. Use `K` / `gK` natively.
- **Folding:** Disabled by default through `persist-toggle`. Toggle with `<leader>uf`.
- **LazyFile event:** Custom event alias for `BufReadPost + BufNewFile + BufWritePre`, defined in `config/lazy.lua`.

Persistent toggles and their registry IDs are listed in [preferences.md](preferences.md).
Debug-test mappings close the summary; regular runs honor `test_summary_on_run`.
