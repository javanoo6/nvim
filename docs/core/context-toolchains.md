# C/C++ Toolchains and External Helpers

Part of [session context](session-context.md). clangd bootstrap, CloudFS picker example, LeetCode helpers.

## C and C++ Toolchains

- Treesitter covers C, C++, and CMake. clangd provides completion, diagnostics,
  navigation, rename, and clang-tidy diagnostics. Use
  `:LspClangdSwitchSourceHeader` to switch between an implementation and its
  header. `<leader>cf` and format-on-save use clang-format and the nearest
  `.clang-format`. Mason supplies the host clangd on supported platforms and can
  install clang-format when it is missing from PATH. Linux ARM64 uses an existing
  clangd or installs `conda:clang-tools@23.1.6` with mise because Mason lacks an
  ARM64 build. The user-local install is added to Neovim's PATH; `:ClangdInstall`
  retries failures. Arch Linux ARM also provides clangd in the `clang` package.
- `<leader>ct` or `:CppToolchain` chooses host or Docker tooling for the
  current project. The picker can change the local Docker image, project
  mount, build/compile database directory, and both LLVM executable names.
  It saves the selection in Neovim state by project root and restarts that
  project's clangd. `:CppToolchainInfo` shows the selected command and database
  path. Docker images must be available locally and include the selected
  executables. Navigation within the project is mapped back to the checkout.
  External headers may be readable only inside the container.
- Host tools are the default for every workspace. Generate
  `compile_commands.json` with the project's build workflow, then select
  its directory in the picker. For CMake, that usually means configuring
  with `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`. Docker compilation databases
  should use the paths that clangd sees inside the container. If the
  database was missing when clangd started, restart clangd after generating it.

### CloudFS picker example

- Choose **Configure Docker toolchain**. For builder version `0.2.10`,
  enter image `cloudfs-nvim:0.2.10`, container path `/cloudfs`, database
  directory `ci/build`, and executables `clangd-19` and `clang-format-19`.
  CloudFS uses C++17 and enforces clang-format 19 with its `.clang-format`.
- CloudFS generates the database with `./ci/build.sh -c`. It runs and
  debugs tests with `./ci/run_tests.sh` and `./ci/run_tests.sh -d`. The
  scripts manage their own builder, and tests require the deployed minikube
  stack and `/dev/fuse`.
- The CloudFS builder includes clang-format 19. Add clangd 19 in a
  companion image. For builder version 0.2.10 on this host, use the
  following recipe. Update the base reference and tag when the builder
  version changes. The clangd config accounts for a Boost 1.74 header
  that Clang 19 rejects under its enum constexpr conversion diagnostic.

  ```sh
  docker build -t cloudfs-nvim:0.2.10 - <<'EOF'
  FROM 192.168.49.250:5000/cloudfs-builder:0.2.10
  RUN sed -i 's|http://mirror.qboard.tech/repository/debian|https://deb.debian.org/debian|g' /etc/apt/sources.list.d/debian.sources \
      && apt-get update \
      && apt-get install -y --no-install-recommends clangd-19 \
      && rm -rf /var/lib/apt/lists/*
  ENV XDG_CONFIG_HOME=/etc/cloudfs-editor
  RUN mkdir -p "$XDG_CONFIG_HOME/clangd" \
      && printf '%s\n' 'If:' '  PathMatch: /cloudfs/.*' 'CompileFlags:' \
      '  Add: [-Wno-enum-constexpr-conversion]' > "$XDG_CONFIG_HOME/clangd/config.yaml"
  EOF
  ```

## External Workflow Helpers

- LeetCode DSA roadmap selection/query logic lives in
  [lua/util/leetcode_roadmap.lua](../../lua/util/leetcode_roadmap.lua);
  [lua/plugins/leetcode.lua](../../lua/plugins/leetcode.lua)
  only handles plugin setup, cookie refresh, and keymaps.
- `:LeetCookies` refreshes the plugin's owner-only cache from the Firefox
  cookies for `leetcode.com`. An existing `lua/private.lua` can seed a
  missing cache. Refresh leaves that file intact.
