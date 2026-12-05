# C/C++ Toolchains and External Helpers

Part of [session context](session-context.md). clangd bootstrap, Docker toolchain, CloudFS recipe, LeetCode helpers.

## C and C++ Toolchains

- Treesitter covers C, C++, and CMake; `clangd` handles LSP and clang-tidy (`:LspClangdSwitchSourceHeader` toggles source/header); `clang-format` formats via
  Conform using the nearest `.clang-format`.
- Mason supplies host `clangd` and `clang-format` on supported platforms. On Linux ARM64, uses existing `clangd` or installs `conda:clang-tools@23.1.6` via
  `mise` (`:ClangdInstall` retries).
- `<leader>ct` / `:CppToolchain` selects host (default) or Docker tooling per project root (image, mount path, compile-db dir, executable names), saves in
  Neovim state, and restarts `clangd`. `:CppToolchainInfo` shows the active config.
- Generate `compile_commands.json` (e.g. CMake `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`) and restart `clangd` if it was missing at startup. Docker compile databases
  must use container paths.

### CloudFS Docker Example

- Select **Configure Docker toolchain**: image `cloudfs-nvim:0.2.10`, container path `/cloudfs`, database dir `ci/build`, executables `clangd-19` and
  `clang-format-19`.
- Build DB with `./ci/build.sh -c`; run/debug tests with `./ci/run_tests.sh` (`-d` for debug; requires minikube + `/dev/fuse`).
- Companion image adding `clangd-19` and Boost 1.74 enum-conversion workaround:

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

## LeetCode Helpers

- DSA roadmap picker lives in [lua/util/leetcode_roadmap.lua](../../lua/util/leetcode_roadmap.lua); [lua/plugins/leetcode.lua](../../lua/plugins/leetcode.lua)
  handles setup, cookie refresh, and keymaps.
- `:LeetCookies` refreshes the owner-only cookie cache from Firefox (`lua/private.lua` can seed a missing cache and stays untouched).
