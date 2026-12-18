.PHONY: check check-format check-lint check-config check-compatibility format

MASON_BIN ?= $(HOME)/.local/share/nvim/mason/bin
STYLUA ?= $(MASON_BIN)/stylua
SELENE ?= $(or $(wildcard $(MASON_BIN)/selene),$(shell command -v selene 2>/dev/null),selene)
NVIM_BIN ?= nvim
LUA_TARGETS := init.lua lua after tests

check: check-format check-lint check-config

check-format:
	$(STYLUA) --check $(LUA_TARGETS)

check-lint:
	$(SELENE) $(LUA_TARGETS)

check-config: check-compatibility
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/selene_bootstrap.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/dap_ui.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/config_refinement.lua DiffviewOpen
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/neotest_scope.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/neotest_summary.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/neotest_repeat.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/neotest_intellij.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/python_venv_picker.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/root_policy.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/responsiveness.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/lsp_rename.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/session_scrub.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/session_neotree.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/neotree_preview.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/session_workspace.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/live_hunks.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/conflict_markers.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/lazy_bootstrap.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/lazygit_layout.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/portability.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/format_dir.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/gotestsum_build.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/markdown_images.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/markdown_mermaid.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/gif_viewer.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/audit_plugins.lua

check-compatibility:
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/persist_preferences.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/compatibility.lua
	$(NVIM_BIN) --headless -u NONE -i NONE -l tests/java_virtual_buffers.lua

format:
	$(STYLUA) $(LUA_TARGETS)
