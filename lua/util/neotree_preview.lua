-- Lightweight floating preview for Neo-tree.
-- Upstream Preview.show/setBuffer calls bufadd() + bufload() on every hovered
-- file and directory, firing BufAdd/BufReadPre/BufReadPost/FileType and
-- attaching LSP servers, gitsigns, and linters to background buffers.
-- For floating previews of unloaded files, read directly from disk and apply
-- filetype/Treesitter highlighting inside the scratch preview buffer instead.

local M = {}

local MAX_PREVIEW_BYTES = 1024 * 1024
local LARGE_FILE_LINES = 200

local placeholder_buf

local function get_placeholder_buf()
  if placeholder_buf and vim.api.nvim_buf_is_valid(placeholder_buf) then
    return placeholder_buf
  end
  placeholder_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[placeholder_buf].bufhidden = "hide"
  vim.bo[placeholder_buf].swapfile = false
  return placeholder_buf
end

local function clear_preview_buf(preview, lines)
  pcall(vim.treesitter.stop, preview.bufnr)
  vim.bo[preview.bufnr].modifiable = true
  vim.api.nvim_buf_set_lines(preview.bufnr, 0, -1, false, lines or { "" })
  vim.bo[preview.bufnr].syntax = ""
  vim.api.nvim_win_set_buf(preview.winid, preview.bufnr)
  vim.wo[preview.winid].number = true
end

local function apply_highlighting(bufnr, path, lines, size)
  if size > MAX_PREVIEW_BYTES or size > 1000 * math.max(#lines, 1) then
    vim.bo[bufnr].syntax = ""
    return
  end
  local ft = vim.filetype.match({ filename = path, contents = lines }) or ""
  if ft == "" then
    vim.bo[bufnr].syntax = ""
    return
  end
  local has_lang, lang = pcall(vim.treesitter.language.get_lang, ft)
  lang = (has_lang and lang) or ft
  local has_parser, parser = pcall(vim.treesitter.get_parser, bufnr, lang, { error = false })
  has_parser = has_parser and parser ~= nil
  if has_parser then
    has_parser = pcall(vim.treesitter.start, bufnr, lang)
  end
  if not has_parser then
    vim.bo[bufnr].syntax = ft
  end
end

local function render_path(preview, path, node_type)
  preview:clearHighlight()
  if preview._custom_preview_path == path then
    return
  end
  preview._custom_preview_path = path

  if node_type == "directory" or vim.fn.isdirectory(path) == 1 then
    clear_preview_buf(preview)
    return
  end

  if preview.config and preview.config.use_snacks_image then
    local ok_img, image = pcall(require, "snacks.image")
    if ok_img and image.supports(path) then
      pcall(vim.treesitter.stop, preview.bufnr)
      image.placement.new(preview.bufnr, path)
      vim.bo[preview.bufnr].modifiable = true
      vim.api.nvim_win_set_buf(preview.winid, preview.bufnr)
      return
    end
  end

  local stat = vim.uv.fs_stat(path)
  if not stat or stat.type ~= "file" or vim.fn.filereadable(path) ~= 1 then
    clear_preview_buf(preview)
    return
  end

  local ok_read, lines
  if stat.size > MAX_PREVIEW_BYTES then
    ok_read, lines = pcall(vim.fn.readfile, path, "", LARGE_FILE_LINES)
  else
    ok_read, lines = pcall(vim.fn.readfile, path)
  end
  if not ok_read or type(lines) ~= "table" then
    clear_preview_buf(preview)
    return
  end

  pcall(vim.treesitter.stop, preview.bufnr)
  vim.bo[preview.bufnr].modifiable = true
  vim.api.nvim_buf_set_lines(preview.bufnr, 0, -1, false, lines)
  vim.api.nvim_win_set_buf(preview.winid, preview.bufnr)
  vim.wo[preview.winid].number = true
  apply_highlighting(preview.bufnr, path, lines, stat.size)
end

function M.setup()
  local preview = require("neo-tree.sources.common.preview")
  if preview._custom_lightweight_float then
    return
  end
  preview._custom_lightweight_float = true

  local pending_path
  local pending_type
  local orig_show = preview.show
  local orig_set_buffer = preview.setBuffer
  local orig_revert = preview.revert

  function preview:revert()
    self._custom_preview_path = nil
    return orig_revert(self)
  end

  function preview:setBuffer(bufnr)
    if bufnr == placeholder_buf and self.config and self.config.use_float and pending_path then
      local eventignore = vim.opt.eventignore
      vim.opt.eventignore:append("BufEnter,BufWinEnter")
      local ok, err = pcall(render_path, self, pending_path, pending_type)
      vim.opt.eventignore = eventignore
      if not ok then
        error(err)
      end
      return
    end
    self._custom_preview_path = nil
    if self.config and self.config.use_float and type(self.bufnr) == "number" and vim.api.nvim_buf_is_valid(self.bufnr) then
      pcall(vim.treesitter.stop, self.bufnr)
    end
    return orig_set_buffer(self, bufnr)
  end

  preview.show = function(state)
    local node = state and state.tree and state.tree:get_node()
    if not node then
      return
    end
    if not (state.config and state.config.use_float) or (node.extra and node.extra.bufnr) then
      return orig_show(state)
    end

    local path = node.path or node:get_id()
    if type(path) ~= "string" or path == "" then
      return orig_show(state)
    end

    -- Reuse an already-loaded buffer so unsaved edits are previewed accurately.
    local existing = vim.fn.bufnr(path)
    if existing > 0 and vim.api.nvim_buf_is_loaded(existing) then
      return orig_show(state)
    end

    local saved_extra = node.extra
    local proxy_extra = saved_extra and vim.tbl_extend("force", {}, saved_extra) or {}
    proxy_extra.bufnr = get_placeholder_buf()
    node.extra = proxy_extra
    pending_path = path
    pending_type = node.type
    local ok, err = pcall(orig_show, state)
    pending_path = nil
    pending_type = nil
    node.extra = saved_extra
    if not ok then
      error(err)
    end
  end
end

return M
