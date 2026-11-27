# Plugin update tracker

Baseline: 2026-11-10. Includes all 97 plugins in `lazy-lock.json`, including shared
and transitive dependencies. Baseline revisions describe the lockfile, not a
verification of installed checkouts. Updates are recorded under Completed.

Lockfile resync (2026-11-27): the lock commits of `conform.nvim`, `friendly-snippets`, `gitsigns.nvim`, `nui.nvim`, `nvim-lint`, `nvim-treesitter` and
`nvim-treesitter-textobjects` were absent from the installed checkouts' history. Lazy rewrote the lock to the installed revisions. Their baselines below are the
old, unverified lock values; treat the installed revision as the true baseline.

## Update workflow

- Begin with committed changes and passing checks so rollback is straightforward.
- Pick one unchecked plugin below; review upstream changes and applicable
  [compatibility patch contracts](../core/compatibility-patches.md).
- Run `:Lazy update {plugin-name}` using the exact entry name. Review all changed
  revisions: dependency updates and build hooks may affect more than one plugin.
- Preserve configured branch/version constraints. An explicit commit pin requires
  deliberate review before changing it. Do not bypass compatibility revision gates
  merely by accepting new hashes.
- Inspect config/lockfile diffs, run `make check-compatibility` and `make check`,
  and perform the relevant interactive checks from the compatibility registry.
- Record the date, resulting revision, validation, and blockers. Check an entry
  only after accepting its update or explicitly deciding to retain its revision.
- Update affected findings in the [audit tracker](2026-11-10-configuration-audit.md).
  Keep each update separately reviewable before moving to the next plugin.
- If plugins must update together, document the coupling and validate the smallest
  necessary group together. Record rollback details when an update is rejected.

Mason packages, downloaded servers, parsers, and the standalone formatter submodule
have their own versions and are outside this plugin checklist.

## Pending plugins

Alphabetical order is for lookup, not a prescribed update sequence. Source references
identify specs mentioning a plugin when found; transitive dependencies may lack one.
Move accepted entries to Completed at the bottom, retaining their evidence.

- [x] **Comment.nvim**
    - Baseline: `e30b7f2008e52442154b66f7c519bfd2f1e32acb`; lockfile branch: `master`.
    - Spec: `lua/plugins/coding.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `e30b7f2008e52442154b66f7c519bfd2f1e32acb`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **FixCursorHold.nvim**
    - Baseline: `1900f89dc17c603eec29960f57c00bd9ae696495`; lockfile branch: `master`.
    - Spec: `lua/plugins/neotest.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `1900f89dc17c603eec29960f57c00bd9ae696495`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **LuaSnip**
    - Baseline: `0abc8f390b278c3b4aabc4c004ac8a088b65cf24`; lockfile branch: `master`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `0abc8f390b278c3b4aabc4c004ac8a088b65cf24`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **actions-preview.nvim**
    - Baseline: `0ac9c2aa3cfc8c885321c0862b50b6b1c3392405`; lockfile branch: `master`.
    - Spec: `lua/plugins/lsp.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `0ac9c2aa3cfc8c885321c0862b50b6b1c3392405`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **aerial.nvim**
    - Baseline: `28fe6e822ae344544c379d60fcb13c9519a1f08a`; lockfile branch: `master`.
    - Spec: `lua/plugins/aerial.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `28fe6e822ae344544c379d60fcb13c9519a1f08a`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **better-escape.nvim**
    - Baseline: `3f4bc0b326606264ff75967f59091b5ddada0554`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `3f4bc0b326606264ff75967f59091b5ddada0554`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **bufferline.nvim**
    - Baseline: `655133c3b4c3e5e05ec549b9f8cc2894ac6f51b3`; lockfile branch: `main`.
    - Spec: `lua/plugins/ui.lua`.
    - Review: compatibility registry records this revision; inspect its contracts before accepting an update.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `655133c3b4c3e5e05ec549b9f8cc2894ac6f51b3`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **cmp-buffer**
    - Baseline: `b74fab3656eea9de20a9b8116afa3cfc4ec09657`; lockfile branch: `main`.
    - Spec: `lua/plugins/completion.lua`.
    - Review: compatibility registry records this revision; inspect its contracts before accepting an update.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `b74fab3656eea9de20a9b8116afa3cfc4ec09657`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **cmp-cmdline**
    - Baseline: `d126061b624e0af6c3a556428712dd4d4194ec6d`; lockfile branch: `main`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `d126061b624e0af6c3a556428712dd4d4194ec6d`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **cmp-nvim-lsp-signature-help**
    - Baseline: `fd3e882e56956675c620898bf1ffcf4fcbe7ec84`; lockfile branch: `main`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `fd3e882e56956675c620898bf1ffcf4fcbe7ec84`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **cmp-path**
    - Baseline: `c642487086dbd9a93160e1679a1327be111cbc25`; lockfile branch: `main`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `c642487086dbd9a93160e1679a1327be111cbc25`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **cmp_luasnip**
    - Baseline: `98d9cb5c2c38532bd9bdb481067b20fea8f32e90`; lockfile branch: `master`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `98d9cb5c2c38532bd9bdb481067b20fea8f32e90`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **conform.nvim**
    - Baseline: `619363c30309d29ffa631e67c8183f2a72caa373`; lockfile branch: `master`.
    - Spec: `lua/plugins/formatting.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `016802de402556da54c36bd7359b441266b01cdd`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **diffview.nvim**
    - Baseline: `4516612fe98ff56ae0415a259ff6361a89419b0a`; lockfile branch: `main`.
    - Spec: `lua/plugins/git.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `4516612fe98ff56ae0415a259ff6361a89419b0a`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **dressing.nvim**
    - Baseline: `2d7c2db2507fa3c4956142ee607431ddb2828639`; lockfile branch: `master`.
    - Spec: `lua/plugins/ui.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `2d7c2db2507fa3c4956142ee607431ddb2828639`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **glance.nvim**
    - Baseline: `e813e1230d7aba362df19e7d292f6f6766277af1`; lockfile branch: `fix/fs-read-nil-glance-list`.
    - Spec: `lua/plugins/glance.lua`.
    - Review: compatibility registry records this revision; inspect its contracts before accepting an update.
    - Caution: Preserve configured fork branch `fix/fs-read-nil-glance-list` and its unreadable-file fix.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `e813e1230d7aba362df19e7d292f6f6766277af1`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **harpoon**
    - Baseline: `1bc17e3e42ea3c46b33c0bbad6a880792692a1b3`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `1bc17e3e42ea3c46b33c0bbad6a880792692a1b3`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **intellij-lsp.nvim**
    - Baseline: `77dc3e118a381e59f0d0b3e368e4b3a088280ab7`; lockfile branch: `main`.
    - Spec: `lua/plugins/intellij-lsp.lua`.
    - Review: compatibility registry records this revision; inspect its contracts before accepting an update.
    - Caution: Explicit commit pin; read `docs/java/java-workflow.md` and review the server bundle before changing it.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `4e0ec7eda088dbf3e183107867d78cb4a4e31d1b` (pin updated in `lua/plugins/intellij-lsp.lua`; server
      bundle 271.2085.0).
    - Upstream: 10 commits. The bundle moved from 263.7084.0 to 271.2085.0, which removed `intellij.java.resolveLaunch` and
      `intellij.java.resolveBuildCommand` (verified "Unknown command" on a real server), so the old `java_launch` and `neotest_intellij` could no longer build
      or run anything. New upstream: server-side build and run over one DAP launch, built-in test runner with lenses (`<leader>rt`/`<leader>dt`; not enabled
      here), one shared server per project through `lsp-router`, movable or disabled keymaps (`keymaps = false` is already set), stack-frame preview in the
      debug panel.
    - Adapted: `util/java_launch.lua` now saves the source and delegates to the plugin's launch (the server builds first; "skip build" is gone);
      `util/neotest_intellij.lua` was rewritten to use `intellij.jvm.resolveTestLaunch`, the `intellij_jvm` DAP adapter and the plugin's TeamCity parser, with
      results mapped onto Neotest positions. neotest-java stays for discovery only. The plugin's own test runner has no Neotest integration (no discovery tree,
      summary, failed rerun or scoped runs), so it does not replace neotest-java.
    - Validation: `make check` (new `tests/neotest_intellij.lua` included). Against a real 271.2085.0 server and a scratch Maven/JUnit 5 project: main-class
      run, file/dir/nearest Neotest runs, failing test with message and source line, parameterized aggregation, debug-strategy test run, and a compile error all
      behaved correctly. Not exercised: Gradle, breakpoints under the debug panel, TestNG/JUnit 4, multi-module projects, and two Neovims sharing a server.
    - Blockers: none known.

- [x] **kanagawa.nvim**
    - Baseline: `bb85e4bfc8d89b0e62c8fa53ccdd13d12e2f77b3`; lockfile branch: `master`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `bb85e4bfc8d89b0e62c8fa53ccdd13d12e2f77b3`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **lazy.nvim**
    - Baseline: `306a05526ada86a7b30af95c5cc81ffba93fef97`; lockfile branch: `main`.
    - Spec: `lua/config/lazy.lua`.
    - Caution: Custom event registration in `lua/config/lazy.lua` uses manager internals.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `306a05526ada86a7b30af95c5cc81ffba93fef97`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **leetcode.nvim**
    - Baseline: `4e8b3683940a8377379ce9398e7f329e3560b42c`; lockfile branch: `master`.
    - Spec: `lua/plugins/leetcode.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `4e8b3683940a8377379ce9398e7f329e3560b42c`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **lspkind.nvim**
    - Baseline: `c7274c48137396526b59d86232eabcdc7fed8a32`; lockfile branch: `master`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `c7274c48137396526b59d86232eabcdc7fed8a32`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **lualine.nvim**
    - Baseline: `221ce6b2d999187044529f49da6554a92f740a96`; lockfile branch: `master`.
    - Spec: `lua/plugins/ui.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `221ce6b2d999187044529f49da6554a92f740a96`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **marks.nvim**
    - Baseline: `f353e8c08c50f39e99a9ed474172df7eddd89b72`; lockfile branch: `master`.
    - Spec: `lua/plugins/marks.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `f353e8c08c50f39e99a9ed474172df7eddd89b72`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **mason-tool-installer.nvim**
    - Baseline: `443f1ef8b5e6bf47045cb2217b6f748a223cf7dc`; lockfile branch: `main`.
    - Spec: `lua/plugins/mason.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `443f1ef8b5e6bf47045cb2217b6f748a223cf7dc`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **mason.nvim**
    - Baseline: `2a6940af80375532e5e9e7c1f2fc6319a1b7a69d`; lockfile branch: `main`.
    - Spec: `lua/plugins/mason.lua`, `lua/plugins/lsp.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `2a6940af80375532e5e9e7c1f2fc6319a1b7a69d`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **noice.nvim**
    - Baseline: `7bfd942445fb63089b59f97ca487d605e715f155`; lockfile branch: `main`.
    - Spec: `lua/plugins/noice.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `7bfd942445fb63089b59f97ca487d605e715f155`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nordic.nvim**
    - Baseline: `9fb62116b891184049c50ca6ffb0d3bc100a1a6e`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `9fb62116b891184049c50ca6ffb0d3bc100a1a6e`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nui.nvim**
    - Baseline: `de740991c12411b663994b2860f1a4fd0937c130`; lockfile branch: `main`.
    - Spec: `lua/plugins/editor.lua`, `lua/plugins/noice.lua`, `lua/plugins/leetcode.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `10fc361835c856ba4233ef5ea135b919bf3dce97`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-dap-go**
    - Baseline: `b4421153ead5d726603b02743ea40cf26a51ed5f`; lockfile branch: `main`.
    - Spec: `lua/plugins/dap.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `b4421153ead5d726603b02743ea40cf26a51ed5f`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-dap-python**
    - Baseline: `1808458eba2b18f178f990e01376941a42c7f93b`; lockfile branch: `master`.
    - Spec: `lua/plugins/dap.lua`, `lua/plugins/python-venv.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `1808458eba2b18f178f990e01376941a42c7f93b`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-dap-virtual-text**
    - Baseline: `fbdb48c2ed45f4a8293d0d483f7730d24467ccb6`; lockfile branch: `master`.
    - Spec: `lua/plugins/dap.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `fbdb48c2ed45f4a8293d0d483f7730d24467ccb6`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-notify**
    - Baseline: `8701bece920b38ea289b457f902e2ad184131a5d`; lockfile branch: `master`.
    - Spec: `lua/plugins/noice.lua`, `lua/plugins/ui.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `8701bece920b38ea289b457f902e2ad184131a5d`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-treehopper**
    - Baseline: `e3861c0231631c6af317d6746bb78fdb428a58f3`; lockfile branch: `master`.
    - Spec: `lua/plugins/motion.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `e3861c0231631c6af317d6746bb78fdb428a58f3`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-treesitter-textobjects**
    - Baseline: `851e865342e5a4cb1ae23d31caf6e991e1c99f1e`; lockfile branch: `main`.
    - Spec: `lua/plugins/treesitter.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `5c7b0263797dfd1bd6202f2b219f3b53a80b2187`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-ts-context-commentstring**
    - Baseline: `6141a40173c6efa98242dc951ed4b6f892c97027`; lockfile branch: `main`.
    - Spec: `lua/plugins/coding.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `6141a40173c6efa98242dc951ed4b6f892c97027`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **nvim-window-picker**
    - Baseline: `6382540b2ae5de6c793d4aa2e3fe6dbb518505ec`; lockfile branch: `main`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `6382540b2ae5de6c793d4aa2e3fe6dbb518505ec`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **onenord.nvim**
    - Baseline: `5240bfb79bcab7e03508626c5283cfc417b79169`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `5240bfb79bcab7e03508626c5283cfc417b79169`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **plenary.nvim**
    - Baseline: `74b06c6c75e4eeb3108ec01852001636d85a932b`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`, `lua/plugins/go-extras.lua`, `lua/plugins/todo-comments.lua`, `lua/plugins/obsidian.lua`, `lua/plugins/leetcode.lua`,
      `lua/plugins/python-venv.lua`, `lua/plugins/neotest.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `74b06c6c75e4eeb3108ec01852001636d85a932b`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **poimandres.nvim**
    - Baseline: `a488957d803943a4201ac3b774913fcafa9e6b3a`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `a488957d803943a4201ac3b774913fcafa9e6b3a`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **project.nvim**
    - Baseline: `8c6bad7d22eef1b71144b401c9f74ed01526a4fb`; lockfile branch: `main`.
    - Spec: `lua/plugins/projects.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `8c6bad7d22eef1b71144b401c9f74ed01526a4fb`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **quicker.nvim**
    - Baseline: `4a6883cb13fe097a20a046eb55f6dffd239276e3`; lockfile branch: `master`.
    - Spec: `lua/plugins/quicker.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `4a6883cb13fe097a20a046eb55f6dffd239276e3`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **scratch.nvim**
    - Baseline: `01e4fa9347941f5fe6bd0ec2581ffc12d3234d66`; lockfile branch: `main`.
    - Spec: `lua/plugins/scratch.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `01e4fa9347941f5fe6bd0ec2581ffc12d3234d66`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **spring-boot.nvim**
    - Baseline: `218c0c26c14d99feca778e4d13f5ec3e8b1b60f0`; lockfile branch: `main`.
    - Result: not applicable (2026-11-27). Not in `lazy-lock.json`, not installed and not referenced by any spec, so the tracker entry is obsolete.

- [x] **telescope-fzf-native.nvim**
    - Baseline: `b25b749b9db64d375d782094e2b9dce53ad53a40`; lockfile branch: `main`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `b25b749b9db64d375d782094e2b9dce53ad53a40`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **themery.nvim**
    - Baseline: `bfa58f4b279d21cb515b28023e1b68ec908584b2`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `bfa58f4b279d21cb515b28023e1b68ec908584b2`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **todo-comments.nvim**
    - Baseline: `31e3c38ce9b29781e4422fc0322eb0a21f4e8668`; lockfile branch: `main`.
    - Spec: `lua/plugins/todo-comments.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `31e3c38ce9b29781e4422fc0322eb0a21f4e8668`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **tokyonight.nvim**
    - Baseline: `cdc07ac78467a233fd62c493de29a17e0cf2b2b6`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `cdc07ac78467a233fd62c493de29a17e0cf2b2b6`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **trouble.nvim**
    - Baseline: `bd67efe408d4816e25e8491cc5ad4088e708a69a`; lockfile branch: `main`.
    - Spec: `lua/plugins/trouble.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `bd67efe408d4816e25e8491cc5ad4088e708a69a`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **undotree**
    - Baseline: `6fa6b57cda8459e1e4b2ca34df702f55242f4e4d`; lockfile branch: `master`.
    - Spec: `lua/plugins/undotree.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `6fa6b57cda8459e1e4b2ca34df702f55242f4e4d`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **venv-selector.nvim**
    - Baseline: `cc4bb3975de8835291f9bb45889e96c6b2795fc4`; lockfile branch: `main`.
    - Spec: `lua/plugins/python-venv.lua`.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `cc4bb3975de8835291f9bb45889e96c6b2795fc4`.
    - Validation / interactive checks / audit IDs / blockers: —.

- [x] **which-key.nvim**
    - Baseline: `3aab2147e74890957785941f0c1ad87d0a44c15a`; lockfile branch: `main`.
    - Spec: `lua/plugins/ui.lua`.
    - Review: compatibility registry records this revision; inspect its contracts before accepting an update.
    - Result: current (no newer upstream commits). Date: 2026-11-27. Accepted revision: `3aab2147e74890957785941f0c1ad87d0a44c15a`.
    - Validation / interactive checks / audit IDs / blockers: —.

## Completed

Retain baseline revisions and validation evidence when moving accepted entries here.

- [x] **cmp-nvim-lsp**
    - Baseline: `cbc7b02bb99fae35cb42f514762b89b5126651ef`; lockfile branch: `main`.
    - Spec: `lua/plugins/intellij-lsp.lua`, `lua/plugins/lsp.lua`, `lua/plugins/completion.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `cd4ee08a988deb47ac3726f418fb27fe1a95729d`.
    - Upstream: 1 commit, a bug fix (`default_capabilities` read `override.snippetSupport` for `contextSupport`; now reads `override.contextSupport`). No new
      features, no API change. Local callers pass no override, so behavior is unchanged; no adaptation needed.
    - Validation: `make check-compatibility` passed. No interactive check needed.

- [x] **flash.nvim**
    - Baseline: `fcea7ff883235d9024dc41e638f164a450c14ca2`; lockfile branch: `main`.
    - Spec: `lua/plugins/motion.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `5f0f270fdc7c5b0c21d903ee85b9cb06f2ac636a`.
    - Upstream: 1 code commit. Adds Neovim 0.13 support (FFI search-state struct, gated on `has("nvim-0.13")`) and a small treesitter-mode tweak; rest is vimdoc
      regeneration. No new user features, no API change, nothing to adapt on Neovim 0.12.6.
    - Validation: `make check-compatibility` passed; headless `require("flash").setup({})` loads. Interactive jump not exercised.

- [x] **oil.nvim**
    - Baseline: `b73018b75affd13fa38e2fc94ef753b465f770d7`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `d3733d933833a0e59b813ecec99341527adf0c28`.
    - Upstream: 1 commit, bug fix: `recursive_delete`/`recursive_copy` callback now fires once on error (no more double callback). No new features, no API
      change.
    - Validation: `make check-compatibility` passed. Interactive oil delete/copy not exercised.

- [x] **nvim-spider**
    - Baseline: `7f021426d4a615ea8f11cabed434b1f20376abae`; lockfile branch: `main`.
    - Spec: `lua/plugins/motion.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `38f74f733734566bec3b23a9dcf968a5a5559cd6`.
    - Upstream: 1 commit, CI-only (`actions/stale` bump). No code change.
    - Validation: `make check-compatibility` passed.

- [x] **persist-toggle.nvim**
    - Baseline: `06ac63f8bda494d52fd002d3ae4cd14ab5d152eb`; lockfile branch: `main`.
    - Spec: `lua/plugins/persist-toggle.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `70369015438c84c1de52f73e994d68e2fb38a2d3`.
    - Upstream: 1 commit, README/TODO section only. No code change.
    - Validation: `make check-compatibility` passed (persist preference checks included).

- [x] **nvim-nio**
    - Baseline: `21f5324bfac14e22ba26553caf69ec76ae8a7662`; lockfile branch: `master`.
    - Spec: `lua/plugins/dap.lua`, `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `edcc181a875301dd21840189aa2f2f9ad69fc172`.
    - Upstream: 1 commit, deprecation fix: `nio.lsp` used dot-calls on `vim.lsp.Client` methods that warn via `vim.deprecate` since Neovim 0.11; now uses colon
      calls. Registry-tracked dependency of neotest. No local code uses `nio.lsp`; no adaptation needed.
    - Validation: `make check-compatibility` passed; registry revision updated. Interactive neotest run not exercised.

- [x] **neotest-python**
    - Baseline: `51c453d57f8d5156671b42ea57fafa2e1c9fb641`; lockfile branch: `master`.
    - Spec: `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `1b56ca4ba51c6014f986d6548ee629bdc95589d1`.
    - Upstream: 1 commit, README-only (removes nvim-treesitter reference). No code change.
    - Validation: `make check-compatibility` passed; registry revision updated.

- [x] **fidget.nvim**
    - Baseline: `6f793b2bcd2d35e201c09520f698bb763220908a`; lockfile branch: `main`.
    - Spec: `lua/plugins/lsp.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `9e0201673e08e997e7cf52afca5565c70bd117f3`.
    - Upstream: 2 commits (1 doc regen). Bug fix: namespace id now created inside `set_namespace_hl()` (fixes `ns_id` error). No new features, no API change.
    - Validation: `make check` passed.

- [x] **telescope.nvim**
    - Baseline: `427b576c16792edad01a92b89721d923c19ad60f`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`, `lua/plugins/scratch.lua`, `lua/plugins/leetcode.lua`, `lua/plugins/projects.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `1e1bab730218eaf97fce743be3f56e51075928ac`.
    - Upstream: 2 commits, both fixes. (1) The previewer MIME check ran `file` through a shell with the file name, so names containing `$(...)`, backticks or
      `"` executed code or broke; it now uses `vim.system` without a shell (a real security fix for previewing hostile file names). (2) The async oneshot finder
      replay loop yielded on every entry (`index % n` was always truthy); now yields every `await_count` entries, so partly re-scored results no longer flicker
      on prompt changes. No API change.
    - Validation: `make check` passed. Interactive picker not exercised.

- [x] **lazygit.nvim**
    - Baseline: `a04ad0dbc725134edbee3a5eea29290976695357`; lockfile branch: `main`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `8557434b285217fd0e284da252638567cebb3240`.
    - Upstream: 2 commits. New feature: optional worktree-aware sync after exiting lazygit (`g:lazygit_worktree_switch`, default off) that updates the cwd and
      remaps open buffers by relative path; the other commit is README only. Not enabled here; it could help if you use git worktrees, but it may interact with
      the local root/session helpers, so enable it only after a deliberate check. No API change.
    - Validation: `make check` passed. `tests/lazygit_layout.lua` passed. Interactive LazyGit not exercised.

- [x] **vim-illuminate**
    - Baseline: `8629e6b2dfa8c66677b9d489eb02480cbcfa9599`; lockfile branch: `master`.
    - Spec: `lua/plugins/ui.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `1cc33d347c574c3bd21a4852fc9ffed677c1c58c`.
    - Upstream: 2 commits. The `treesitter` provider was dropped from the default provider list and `has_parser` was replaced with `parsers[lang]` for the
      nvim-treesitter `main` branch. The local config already sets `providers = { "lsp", "regex" }`, so behavior is unchanged. No adaptation needed.
    - Validation: `make check` passed.

- [x] **nvim-dap**
    - Baseline: `9e848e09a697ee95302a3ef2dd43fd6eb709e570`; lockfile branch: `master`.
    - Spec: `lua/plugins/dap.lua`, `lua/plugins/intellij-lsp.lua`, `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `cfa2d58f4537aca6ca83e2de1a0d9f1491121264`.
    - Upstream: 3 commits: `winfixbuf` windows are handled when `switchbuf` contains `uselast`, child sessions are searched when opening source buffers, and
      LSP-style types were added for `setVariable`/`setExpression`. Fixes only, no API change.
    - Validation: `make check` passed (DAP UI, config, session, conflict-marker, LazyGit checks included). Interactive use not exercised.

- [x] **nvim-dap-ui**
    - Baseline: `1a66cabaa4a4da0be107d5eda6d57242f0fe7e49`; lockfile branch: `master`.
    - Spec: `lua/plugins/dap.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `cc9dd33aade7f20bae414d0cba163bc60d4d4b43`.
    - Upstream: 3 commits: fixes to the hover prompt fill (redundant `>` removed, fill set at buffer start) and a styling chore. No API change.
    - Validation: `make check` passed (DAP UI, config, session, conflict-marker, LazyGit checks included). Interactive use not exercised.

- [x] **nvim-autopairs**
    - Baseline: `7b9923abad60b903ece7c52940e1321d39eccc79`; lockfile branch: `master`.
    - Spec: `lua/plugins/coding.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `3172f40c16563db871a58f20d205c710ad782311`.
    - Upstream: 5 commits. New feature: endwise rule for Lua `do`-terminated blocks (`for`/`while ... do` now gets `end`). Fixes: pairing after entering insert
      via an action with a count, triple-character handling. No API change; the endwise rule works automatically.
    - Validation: `make check` passed (DAP UI, config, session, conflict-marker, LazyGit checks included). Interactive use not exercised.

- [x] **auto-save.nvim**
    - Baseline: `9aabcb8396224dcbf8d51c0c1d620d88a46e89d7`; lockfile branch: `main`.
    - Spec: `lua/plugins/auto-save.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `141e5b4cb5df51e659fc039e25d227360f4dffcd`.
    - Upstream: 6 commits. Fix: the save `condition` is re-checked immediately before the debounced write, so a buffer whose condition turned false during
      `debounce_delay` is no longer written. Plus integration tests and docs. The local `condition` is cheap and side-effect free, so repeated calls are fine.
      No local patch existed to remove; no adaptation needed.
    - Validation: `make check` passed (DAP UI, config, session, conflict-marker, LazyGit checks included). Interactive use not exercised.

- [x] **nvim-cmp**
    - Baseline: `a1d504892f2bc56c2e79b65c6faded2fd21f3eca`; lockfile branch: `main`.
    - Spec: `lua/plugins/coding.lua`, `lua/plugins/completion.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `fe29aba4117227a6df637bc41e4b4fb4e98864a0`.
    - Upstream: 6 commits. Performance: lazy entry cache, `view.open` filters each source once, faster string/char lookups. Fixes: `TextChanged` updates
      completion only when text is added, `docs_view` variable, arduino-language-server response check. No API change. The local cmp-buffer indexing patch is a
      separate plugin and is untouched.
    - Validation: `make check` passed (DAP UI, config, session, conflict-marker, LazyGit checks included). Interactive use not exercised. Completion popup not
      exercised interactively.

- [x] **evergarden**
    - Baseline: `c2fd38fadc0e3c2b294328ce27c815d18ec3ebc4`; lockfile branch: `main`.

    - Result: accepted. Date: 2026-11-27. Accepted revision: `c8e5e7e67a36694e5d917b7065b26b59b8cb489f`.
    - Upstream: 6 commits: pmenu selection and multi-cursor highlights, deprecated-function alias, utility cleanups. A theme refresh with no API change.
    - Validation: `make check` passed. Colors not inspected visually.

- [x] **toggleterm.nvim**
    - Baseline: `50ea089fc548917cc3cc16b46a8211833b9e3c7c`; lockfile branch: `main`.
    - Spec: `lua/plugins/terminal.lua`.
    - Result: retained (tag-pinned). Date: 2026-11-27. Accepted revision: `50ea089fc548917cc3cc16b46a8211833b9e3c7c`.
    - Upstream: `lua/plugins/terminal.lua` sets `version = "*"`, so lazy stays on the latest release tag (v2.13.1). The 3 upstream commits after it are
      unreleased, including a new `:TermNew` command that opens a terminal at the next free count. Retained; revisit when a release ships.
    - Validation: No change to revision; registry revision unchanged.

- [x] **git-conflict.nvim**
    - Baseline: `4bbfdd92d547d2862a75b4e80afaf30e73f7bbb4`; lockfile branch: `main`.
    - Spec: `lua/plugins/git.lua`.
    - Result: retained (tag-pinned). Date: 2026-11-27. Accepted revision: `4bbfdd92d547d2862a75b4e80afaf30e73f7bbb4`.
    - Upstream: `lua/plugins/git.lua` sets `version = "*"`, so lazy stays on release tag v2.1.0. The 4 newer commits are unreleased: a
      `<Plug>(git-conflict-base)` mapping, commands now route through `<Plug>` mappings, and type fixes. Upstream still calls the removed
      `vim.diagnostic.disable()` API, so the local diagnostic patch stays. Retained.
    - Validation: No change to revision; registry revision unchanged.

- [x] **grug-far.nvim**
    - Baseline: `c69859c1d5427ab5fc7ed12380ab521b4e336691`; lockfile branch: `main`.
    - Spec: `lua/plugins/grug-far.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `91b7e58b6ffc6ddad5acb7a7c1df21257724449e`.
    - Upstream: 7 commits. New: `on_after_replace_all` option, a callback after a successful replace-all (not used here, and could drive a quickfix refresh or
      notification). Fixes: end-of-line detection for buffer ranges, ripgrep result parsing and replace. No API change.
    - Validation: `make check` passed.

- [x] **indent-blankline.nvim**
    - Baseline: `d28a3f70721c79e3c5f6693057ae929f3d9c0a03`; lockfile branch: `master`.
    - Spec: `lua/plugins/ui.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `fbc6d88222b5f75613cb95a22e89aa2f4e318a81`.
    - Upstream: 8 commits. New: `listchars` `leadtab` support. Perf: skips fold lookup for non-current buffers. Fixes: scope index in space-indented files,
      fennel scope config, LuaLS warnings on nightly. No API change.
    - Validation: `make check` passed.

- [x] **nvim-web-devicons**
    - Baseline: `dad71387de386a946b123079d0e53f23028f3abd`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`, `lua/plugins/trouble.lua`, `lua/plugins/aerial.lua`, `lua/plugins/ui.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `0dc0cfb0c6858041174a53c7aa4adaf65e994b3c`.
    - Upstream: 9 commits, mostly new icons (taskfile, heic, wgsl, LLVM dragon for clang files, updated Elixir and Vite) plus opt-in prefix matching for
      filenames. Icons appear automatically. No API change.
    - Validation: `make check` passed.

- [x] **tiny-inline-diagnostic.nvim**
    - Baseline: `6264451f14119d63a52580e5198d6baf8518b0b2`; lockfile branch: `main`.
    - Spec: `lua/plugins/lsp.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `6e8ced487784ddc1e2dabf58a379b3d84b333b16`.
    - Upstream: 9 commits, fixes: no failure on NUL bytes in messages or lines, diagnostics without a string message, `unpack` limit on buffers with more than
      8000 diagnostics, inlay hints on empty lines. Plus a display-width refactor. No API change.
    - Validation: `make check` passed.

- [x] **yanky.nvim**
    - Baseline: `020c22d0cfa60358569e49d1d7b91630f175aef0`; lockfile branch: `main`.
    - Spec: `lua/plugins/coding.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `edcbe0f6d693b9e7860626094f886a2d79cfe63b`.
    - Upstream: 10 commits. New: `ring.filter` option, a function that decides which yanks enter the history, for example dropping whitespace-only yanks. Fixes:
      last put region, visual replace from the snacks picker. No API change; the local `util/yank_history` helper still works (`tests/yank_history.lua` passed,
      10 checks). Possible improvement: add a `ring.filter` that rejects whitespace-only yanks.
    - Validation: `make check` passed. `tests/yank_history.lua` passed.

- [x] **vague.nvim**
    - Baseline: `49fe06ad33d8847b931ba4279197bda222374cd1`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `73f8aaa866bf3d14dd0b0ab9e48c11794c1cb7ab`.
    - Upstream: 7 commits: startup perf for the colorscheme, removed redundant highlight groups, `LspReference*` now uses the visual color, `syntax_on` check
      fix. Theme tweak, no API change.
    - Validation: `make check` passed. Colors not inspected visually.

- [x] **oxocarbon.nvim**
    - Baseline: `cf49e389c22dab56224e43ae16422ddcd5b61b28`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `cd6523a0836d6e8ee823d343149fd06c7b71fdde`.
    - Upstream: 8 commits: blink.cmp support and fixes (unused here, since you use nvim-cmp), no more hotpot.nvim dependency, luarocks/rocks.nvim packaging. No
      API change.
    - Validation: `make check` passed.

- [x] **mini.ai**
    - Baseline: `2f763720771e192bdf9d2e25bfae339930ba4231`; lockfile branch: `main`.
    - Spec: `lua/plugins/coding.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `813d10a43d5d4eda4816e6a27eb6bf6250f75ea8`.
    - Upstream: 15 commits. Breaking-marked change: `find_textobject` now defaults its reference region from the current mode (the active Visual selection),
      which matters for multicursor; the local config only calls it with explicit regions and its checks pass. Also: `use_nvim_treesitter` is deprecated and now
      warns when set (this config does not set it), Neovim 0.13 multicursor support, `tag` objects allow whitespace before `>`, `custom_textobjects` defaults to
      `{}`. No adaptation needed.
    - Validation: `make check` passed (includes the mini.ai next/previous text-object checks and the Russian input checks). Interactive editing not exercised.

- [x] **mini.surround**
    - Baseline: `19b44c1bbe4eecaf191896b8bec657d5fdd549e4`; lockfile branch: `main`.
    - Spec: `lua/plugins/coding.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `77f376bdebb3440ad13bc40b48062b29bccb7577`.
    - Upstream: 12 commits. `use_nvim_treesitter` deprecation prep, Neovim 0.13 multicursor support, `find()` now updates the jumplist, and a more careful
      surrounding computation. No API change affecting this config.
    - Validation: `make check` passed (includes the mini.ai next/previous text-object checks and the Russian input checks). Interactive editing not exercised.

- [x] **gopher.nvim**
    - Baseline: `27ba078f14dd39fcd5e8a57d7009cdd77450ebbb`; lockfile branch: `main`.
    - Spec: `lua/plugins/go-extras.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `f397bed1c35f29f4f85d60a210650e677a8c5cb4`.
    - Upstream: 11 commits. New: `:GoNew` generates constructors for structs. Faster startup (delayed requires, no startup-config logging), a `table.insert`
      fix. Possible improvement: use `:GoNew` in Go work. No API change.
    - Validation: `make check` passed (includes the mini.ai next/previous text-object checks and the Russian input checks). Interactive editing not exercised.

- [x] **rainbow-delimiters.nvim**
    - Baseline: `a798325b7f36acc62741d1029930a7b96d4dd4bf`; lockfile branch: `master`.
    - Spec: `lua/plugins/treesitter.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `65734f76783705255d9ede8a6e4692e1572801a5`.
    - Upstream: 28 commits. New language queries: Jinja (`htmljinja`), Angular HTML patterns, OCaml grammar fixes, PHP interpolated strings; a local-strategy
      log fix; license/REUSE housekeeping. No API change.
    - Validation: `make check` passed (includes the mini.ai next/previous text-object checks and the Russian input checks). Interactive editing not exercised.

- [x] **mason-lspconfig.nvim**
    - Baseline: `47059d71b42d74b0a1e9f61c1d99d301039c3b5b`; lockfile branch: `main`.
    - Spec: `lua/plugins/lsp.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `761d376b5fbe6b21f659432ffadc1205c660176c`.
    - Upstream: 26 commits, all auto-generated server-mapping updates. No API change.
    - Validation: `make check` passed (includes the mini.ai next/previous text-object checks and the Russian input checks). Interactive editing not exercised.

- [x] **neotest**
    - Baseline: `fb84d87285698f7055f618083c351984449119b8`; lockfile branch: `master`.
    - Spec: `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `27bf921498043f7ecd821d6db68d05de244bbd02`.
    - Upstream: 9 commits. New: `match_limit` parse option so large table-driven test files no longer silently lose positions (available to adapters, not used
      here). Fixes: nil/directory buffers in the client `_start`, an infinite loop in `resolve_plugin_root`, and the subprocess no longer loads nvim-treesitter.
      The private `client` upvalue and methods used by the local scope/failed/sequential helpers are unchanged. No adaptation needed.
    - Validation: `make check` and registry checks passed; registry revision updated. Real test runs (nearest/file/failed rerun/sequential) not exercised
      interactively.

- [x] **neotest-golang**
    - Baseline: `542cbaf37f1233a2723ccd64ce8ed7e3acbd192b`; lockfile branch: `main`.
    - Spec: `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `328186b65409afc85412295e7583537d75003ece`.
    - Upstream: 14 commits (release 2.10.0). New: the adapter disables itself when `go` is not on PATH, and `:checkhealth` reports a configured but missing
      gotestsum runner. Fixes: undeterminable `go env`, trailing separator in the discovered root, `~` expansion. Perf: the test-file suffix is checked before
      the `go env` lookup. File I/O moved to a `lib.file` helper with `vim.uv`. `Adapter.root`, `is_test_file` and `lib.goenv.should_skip(path, cwd)`, which the
      local wrapper uses, are intact. No adaptation needed.
    - Validation: `make check` and registry checks passed; registry revision updated. Real test runs (nearest/file/failed rerun/sequential) not exercised
      interactively.

- [x] **neotest-java**
    - Baseline: `78d236da986cca4dd95cb10b1250c4c6e1508240`; lockfile branch: `main`.
    - Spec: `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `30cbbd23e6dca0309500632052bc3fe2ba4c3d6d`.
    - Upstream: 23 commits, mostly refactors. Plenary replaced by native `vim.system`/`vim.uv`; the JUnit command is now an argv array; the spec builder finds
      the root through an injectable `root_finder`; compile errors no longer abort spec building; positions discovery no longer fails in fast events; method-ID
      resolution falls back to `name()`; `Path` handles Windows drive roots; the installer can check for updates. Upstream `result_builder` now matches
      single-test results to discovered IDs, the same bug your local `result_builder` shadow works around. Your three shadow modules (`file_checker`,
      `root_finder`, `result_builder`) still load and pass their checks. No code adaptation was required, but they still shadow upstream, so the upstream fixes
      in those three files are not active.
    - Validation: `make check-compatibility` (Java virtual-buffer, shadow module and parameterized-result checks) and `make check` passed; registry revision
      updated. NOT verified: a real Maven/Gradle test run, parameterized cases, and the Neotest DAP flow. Run the manual smoke from
      `docs/java/java-test-workflow.md` before relying on it.

- [x] **auto-session**
    - Baseline: `6cde3874a9283c2db55627acca5f28e4fa402320`; lockfile branch: `main`.
    - Spec: `lua/plugins/sessions.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `02a5588f677970a9bc784115c62bef9e5855499b`.
    - Upstream: 49 commits. New: optional per-session ShaDa save/restore (`save_and_restore_shada`, off by default, needs Neovim 0.11+),
      `close_unsupported_windows` can now keep chosen filetypes/buftypes (`preserve_filetypes`/`preserve_buftypes`), closing snacks terminals on save,
      `args_allow_single_directory = false` skips auto-restore whenever any argument is passed. Fixes: `#` and other special characters in session paths (
      `fnameescape`), argv restore suppression for the last session, deprecated command names. Breaking for the local code: the Git watcher now resolves the
      HEAD path itself and requires a relative `.git/HEAD`; the local `util/session_branch.lua` passed an absolute path, so the fresh-start watcher silently
      stopped seeing branch changes (`tests/session_workspace.lua` failed). Adapted: it now passes `.git/HEAD`. Possible improvement: try
      `save_and_restore_shada = true` so each session keeps its own search/command history and registers.
    - Validation: `make check` passed after the adaptation (session scrub 25, workspace 32, and the rest); registry revision updated. Interactive branch switch
      not exercised.

- [x] **md-render.nvim**
    - Baseline: `39c731abe5bf4cfa69c754968a7228299dcbdc69`; lockfile branch: `main`.
    - Spec: `lua/plugins/markdown.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `fc7b492343868b85dea8569310ee892cb098ebf1`.
    - Upstream: 16 commits. New: press `<CR>` or click to enlarge an image, video or diagram; hints on how to enlarge in place; GitHub-style callout colors (
      note/tip/important/warning/caution); pipe tables render inside blockquotes and callouts; every image on a line is shown in order; failed web images say
      why on their placeholder; Mermaid waits for `npx` to install mermaid-cli and reports why a render failed. Fixes: scrolling with wrapped lines, thematic
      breaks, blank line after indented code, pager keys (`<CR>`, `za`, hover hints). The local image-guard and Mermaid-sizing wrappers still pass their checks,
      so no adaptation was needed. Worth trying: the new image zoom.
    - Validation: `make check` passed, including `tests/markdown_images.lua` (8) and `tests/markdown_mermaid.lua` (16), which exercise the local wrappers around
      `setup_images`/`put_image` and `build_content`. Interactive preview (Kitty images, zoom, scrolling) not exercised.

- [x] **obsidian.nvim**
    - Baseline: `ae1f76a75c7ce36866e1d9342a8f6f5b9c2caf9b`; lockfile branch: `main`.
    - Spec: `lua/plugins/obsidian.lua`.
    - Result: retained (tag-pinned). Date: 2026-11-27. Accepted revision: `ae1f76a75c7ce36866e1d9342a8f6f5b9c2caf9b`.
    - Upstream: 18 commits, all unreleased on `main` (including 2024 doc fixes and a missing-vault guard). `lua/plugins/obsidian.lua` sets `version = "*"`, so
      lazy stays on release tag v3.9.0. Retained; nothing to adapt.
    - Validation: No change to revision.

- [x] **nvim-lsp-file-operations**
    - Baseline: `b9c795d3973e8eec22706af14959bc60c579e771`; lockfile branch: `master`.
    - Spec: `lua/plugins/editor.lua`, `lua/plugins/intellij-lsp.lua`, `lua/plugins/lsp.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `a7ac3f9c828c12ec022551a757217759c0d7f97c`.
    - Upstream: 108 commits; effectively a rewrite. Plenary dropped, integrations enabled per-autocmd (faster load), new public `create()`/`rename()`/`delete()`
      functions (arguments changed, flagged breaking), new `:LFO` command with `create`, `delete`, `rename` and `log` subcommands, an `auto_save` option, extra
      neo-tree events, and Neovim 0.13 `vim.uri` support. Local use is only `setup()` and `default_capabilities()` (in `lsp.lua`, `editor.lua`,
      `java_intellij.lua`), both still present, so no adaptation was needed. Possible improvement: `:LFO rename` and the public functions let you trigger
      LSP-aware file renames from outside neo-tree.
    - Validation: `make check` passed; headless `Neotree reveal` opens a tree window with no messages; `require("lsp-file-operations")` `setup()`/
      `default_capabilities()` load. Real file rename/create/delete with an LSP not exercised.

- [x] **neo-tree.nvim**
    - Baseline: `ebd66767191714e008ce73b769518a763ff31bdc`; lockfile branch: `v3.x`.
    - Spec: `lua/plugins/editor.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `1a14083046d96e88e361d1da00761c40d45012f3`.
    - Upstream: 38 commits on `v3.x`. New commands: trash with undo/restore, `select` and `invert_selection` (with persistence and undo), quick jump,
      `git pull`, and `document_symbols.ignore_symbols` to filter the symbol tree. Fixes (22) for the explorer. None of the new commands are mapped here yet.
      The local cwd/root handling and preview patches keep working. Worth trying: add mappings for trash-with-undo and quick jump.
    - Validation: `make check` passed; headless `Neotree reveal` opens a tree window with no messages; `require("lsp-file-operations")` `setup()`/
      `default_capabilities()` load. Real file rename/create/delete with an LSP not exercised.

- [x] **nvim-lspconfig**
    - Baseline: `d224a1920728ba129880efc700d4a0180ac4ecbb`; lockfile branch: `master`.
    - Spec: `lua/plugins/lsp.lua`, `lua/plugins/python-venv.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `76f4cafc49677a34dc8ad8142b773d78ab4a041e`.
    - Upstream: 68 commits, almost all new or updated server definitions (dbt, kconfig, perl_lsp, djlint, roslyn_ls, biome Markdown/YAML, oxfmt for Astro,
      others). You enable servers through `vim.lsp.config`/`vim.lsp.enable`, so nothing changes for servers you do not use. No API change.
    - Validation: `make check` passed; headless `Neotree reveal` opens a tree window with no messages; `require("lsp-file-operations")` `setup()`/
      `default_capabilities()` load. Real file rename/create/delete with an LSP not exercised.

- [x] **friendly-snippets**
    - Baseline: `6cd7280adead7f586db6fccbd15d2cac7e2188b9`; lockfile branch: `main`.
    - Spec: `lua/plugins/completion.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `7a1c9f7897a4eb078b157a04c7af81e5869215b1`.
    - Upstream: Baseline was the old lock value, not in the installed history; the installed revision was the true starting point, and 37 commits followed it.
      New: Liquid/Shopify snippets (tags, filters, schema settings), HTML snippet revisions with class/id/style attributes, Elixir function snippets. Fix: the
      Javadoc scaffold snippet now triggers inside Java code instead of only inside an existing Javadoc block, which helps Java work. Snippets only; no API
      change.
    - Validation: `make check` passed.

- [x] **jb.nvim**
    - Baseline: `1cd3e9aeb81cd4b60b7b094a7900e6fc39d7dd79`; lockfile branch: `main`.
    - Spec: `lua/plugins/colorschemes.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `84e585cbd1fc5c9ed448eacfe7955c6a1c2e7bdc`.
    - Upstream: 70 commits. New: integrations and styling for fff.nvim, ghostty, kitty, nvim-scrollbar, Cursor/multicursor and caret styles, status bar and
      tabs; many PHP, Vue, TypeScript, Lua and Perl highlight improvements; `LspInlayHintReverse` group; a typed config. Fixes: code lens and spellcheck/grammar
      icon colors, mergediff colors, fff list border. A theme refresh; no API change.
    - Validation: `make check` passed. Colors not inspected visually.

- [x] **gitsigns.nvim**
    - Baseline: `eb60cc7b94c46005237fd34170d76f3a089a90aa`; lockfile branch: `main`.
    - Spec: `lua/plugins/git.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `166c03131e6a3528f692dd89f37668d991f17baa`.
    - Upstream: Baseline was the old lock value, not in the installed history; the installed revision was the true starting point, and 27 commits followed it.
      BREAKING for manual use: `:Gitsigns show` now shows a commit (message and patch) like `git show`, so `show HEAD` becomes `show HEAD:%`, `show` becomes
      `show :%`, and `show_commit HEAD` becomes `diff --commit HEAD`. The local config only binds `gs.diffthis` and the display toggles, so no code needed
      changing. Also new: unified/split layouts and `--open` for commit views. Fixes: worktrees inside bare repos and linked worktrees, git-dir watcher
      stability, CRLF handling in diffs, blame with historical filenames and encodings. The registry revision for the persistent-command bridge was updated.
    - Validation: `make check` passed (includes the persistent Gitsigns command checks against the real plugin).

- [x] **nvim-treesitter**
    - Baseline: `4916d6592ede8c07973490d9322f187e07dfefac`; lockfile branch: `main`.
    - Spec: `lua/plugins/go-extras.lua`, `lua/plugins/aerial.lua`, `lua/plugins/treesitter.lua`, `lua/plugins/motion.lua`, `lua/plugins/neotest.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `52773f0d13a0c11d0c3ef33c14ab6ecc1c17148b`.
    - Upstream: Baseline was the old lock value, not in the installed history; the installed revision was the true starting point, and 24 commits followed it.
      Mostly parser revision bumps plus query changes: C moved to a self-maintained fork, C#, Jinja and Hurl parsers/queries updated (marked breaking upstream),
      Cylc support dropped, zsh updated, new Ruby brace-block folding. Parsers were refreshed with `nvim-treesitter` `update()`, and
      `:checkhealth nvim-treesitter` shows no errors or warnings. No config change needed.
    - Validation: `make check` passed (includes the persistent Gitsigns command checks against the real plugin).

- [x] **nvim-lint**
    - Baseline: `a219b2c9e5b4765e5c845aba119dad55806fcaf1`; lockfile branch: `master`.
    - Spec: `lua/plugins/linting.lua`.
    - Result: accepted. Date: 2026-11-27. Accepted revision: `6bf29b9dbdad60b38b489b23309c22ba6d4c915a`.
    - Upstream: Baseline was the old lock value, not in the installed history; the installed revision was the true starting point, and 3 commits followed it.
      New linters (`jactionlint`, `bloc`) and missing-location handling in SARIF results. No API change.
    - Validation: `make check` passed (includes the persistent Gitsigns command checks against the real plugin).
