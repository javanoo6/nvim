local M = {}

local cache_root = vim.fn.stdpath("cache") .. "/html-preview"
local global_group = vim.api.nvim_create_augroup("custom_html_preview", { clear = true })

local DEFAULT_VIEWPORT = { width = 1280, height = 900 }
local MOBILE_VIEWPORT = { width = 390, height = 844 }

---@class HtmlPreviewSession
---@field source_buf number
---@field preview_buf number
---@field win number
---@field mode "split"|"float"
---@field width number
---@field height number
---@field seq number
---@field job? vim.SystemObj
---@field last_png? string

---@type table<number, HtmlPreviewSession>
local sessions = {}
local global_seq = 0
local setup_done = false

local function is_valid_buf(bufnr)
  return type(bufnr) == "number" and vim.api.nvim_buf_is_valid(bufnr)
end

local function is_valid_win(win)
  return type(win) == "number" and vim.api.nvim_win_is_valid(win)
end

local function is_preview_buf(bufnr)
  return is_valid_buf(bufnr) and vim.b[bufnr].html_preview_source_buf ~= nil
end

local function resolve_source_buf(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if is_preview_buf(bufnr) then
    return vim.b[bufnr].html_preview_source_buf
  end
  return bufnr
end

local function resolve_browser()
  local candidates = {}
  if vim.env.HTML_PREVIEW_BROWSER and vim.env.HTML_PREVIEW_BROWSER ~= "" then
    candidates[#candidates + 1] = vim.env.HTML_PREVIEW_BROWSER
  end
  vim.list_extend(candidates, { "chromium", "google-chrome", "chromium-browser" })
  for _, bin in ipairs(candidates) do
    local path = vim.fn.exepath(bin)
    if path ~= "" then
      return path
    end
  end
  return nil
end

local function ensure_cache_dir()
  vim.fn.mkdir(cache_root, "p")
end

local function safe_delete(path)
  if type(path) == "string" and path ~= "" then
    pcall(vim.fn.delete, path, "rf")
  end
end

local function inject_base_href(html, dir)
  if html:lower():find("<base%s") then
    return html
  end
  local base_uri = vim.uri_from_fname(dir)
  if not base_uri:match("/$") then
    base_uri = base_uri .. "/"
  end
  local tag = ('<base href="%s">'):format(base_uri)
  local replaced, count = html:gsub("(<[Hh][Ee][Aa][Dd][^>]*>)", "%1" .. tag, 1)
  if count > 0 then
    return replaced
  end
  return tag .. "\n" .. html
end

local function prepare_source_url(source_buf, seq)
  local name = vim.api.nvim_buf_get_name(source_buf)
  if name ~= "" and not vim.bo[source_buf].modified and vim.fn.filereadable(name) == 1 then
    return vim.uri_from_fname(name), nil
  end

  ensure_cache_dir()
  local lines = vim.api.nvim_buf_get_lines(source_buf, 0, -1, false)
  local content = table.concat(lines, "\n")
  if name ~= "" then
    local dir = vim.fs.dirname(name)
    if dir and dir ~= "" then
      content = inject_base_href(content, dir)
    end
  end

  local temp_html = ("%s/source-%d-%d.html"):format(cache_root, source_buf, seq)
  vim.fn.writefile(vim.split(content, "\n", { plain = true }), temp_html)
  return vim.uri_from_fname(temp_html), temp_html
end

local function set_preview_lines(bufnr, lines)
  if not is_valid_buf(bufnr) then
    return
  end
  vim.bo[bufnr].modifiable = true
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  vim.bo[bufnr].modifiable = false
  vim.bo[bufnr].modified = false
end

local function preview_title(session)
  local name = is_valid_buf(session.source_buf) and vim.api.nvim_buf_get_name(session.source_buf) or ""
  local label = name ~= "" and vim.fs.basename(name) or ("[Buffer %d]"):format(session.source_buf)
  return (" HTML Preview: %s (%dx%d) "):format(label, session.width, session.height)
end

local function update_float_title(session)
  if session.mode ~= "float" or not is_valid_win(session.win) then
    return
  end
  pcall(vim.api.nvim_win_set_config, session.win, {
    title = preview_title(session),
    title_pos = "center",
  })
end

local function cleanup_session(source_buf, close_win)
  local session = sessions[source_buf]
  if not session then
    return
  end
  sessions[source_buf] = nil

  if session.job then
    pcall(session.job.kill, session.job, 15)
    session.job = nil
  end

  if is_valid_buf(session.preview_buf) then
    pcall(function()
      require("snacks.image.placement").clean(session.preview_buf)
    end)
  end

  if close_win and is_valid_win(session.win) then
    pcall(vim.api.nvim_win_close, session.win, true)
  end

  if is_valid_buf(session.preview_buf) then
    pcall(vim.api.nvim_buf_delete, session.preview_buf, { force = true })
  end

  safe_delete(session.last_png)
end

local function render_session(session)
  if not is_valid_buf(session.source_buf) or not is_valid_buf(session.preview_buf) then
    cleanup_session(session.source_buf, true)
    return
  end

  local browser = resolve_browser()
  if not browser then
    set_preview_lines(session.preview_buf, {
      "HTML Preview error: Chromium/Chrome not found.",
      "Install `chromium` or set $HTML_PREVIEW_BROWSER.",
    })
    vim.notify("HTML preview requires chromium or google-chrome", vim.log.levels.ERROR)
    return
  end

  if session.job then
    pcall(session.job.kill, session.job, 15)
    session.job = nil
  end

  ensure_cache_dir()
  global_seq = global_seq + 1
  local seq = global_seq
  session.seq = seq

  local url, temp_html = prepare_source_url(session.source_buf, seq)
  local profile_dir = ("%s/profile-%d-%d"):format(cache_root, session.source_buf, seq)
  local png_path = ("%s/render-%d-%d.png"):format(cache_root, session.source_buf, seq)

  if not session.last_png then
    set_preview_lines(session.preview_buf, {
      ("Rendering HTML preview (%dx%d)..."):format(session.width, session.height),
    })
  end

  local cmd = {
    browser,
    "--headless=new",
    "--user-data-dir=" .. profile_dir,
    "--disable-gpu",
    "--disable-extensions",
    "--disable-background-networking",
    "--disable-sync",
    "--no-first-run",
    "--metrics-recording-only",
    "--hide-scrollbars",
    ("--window-size=%d,%d"):format(session.width, session.height),
    "--screenshot=" .. png_path,
    url,
  }

  session.job = vim.system(cmd, { text = true }, function(res)
    vim.schedule(function()
      safe_delete(profile_dir)
      safe_delete(temp_html)

      local active = sessions[session.source_buf]
      if not active or active ~= session or active.seq ~= seq or not is_valid_buf(session.preview_buf) then
        safe_delete(png_path)
        return
      end

      session.job = nil

      if res.code ~= 0 or vim.fn.filereadable(png_path) ~= 1 then
        safe_delete(png_path)
        local err = vim.trim(res.stderr or "")
        if err == "" then
          err = ("exit code %d"):format(res.code or -1)
        end
        set_preview_lines(session.preview_buf, {
          "HTML preview failed:",
          err,
        })
        vim.notify("HTML preview render failed: " .. err, vim.log.levels.WARN)
        return
      end

      local old_png = session.last_png
      session.last_png = png_path
      update_float_title(session)

      local ok, attach_err = pcall(function()
        require("snacks.image.buf").attach(session.preview_buf, { src = png_path })
      end)
      if not ok then
        set_preview_lines(session.preview_buf, {
          "snacks.image attach failed:",
          tostring(attach_err),
        })
      end

      if old_png and old_png ~= png_path then
        safe_delete(old_png)
      end
    end)
  end)
end

local function create_preview_buf(source_buf)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false
  vim.b[buf].html_preview_source_buf = source_buf
  vim.b[buf].snacks_indent = false

  local close_fn = function()
    cleanup_session(source_buf, true)
  end

  vim.keymap.set("n", "q", close_fn, { buffer = buf, silent = true, desc = "Close HTML preview" })
  vim.keymap.set("n", "r", function()
    M.refresh(source_buf)
  end, { buffer = buf, silent = true, desc = "Refresh HTML preview" })
  vim.keymap.set("n", "m", function()
    M.toggle_mobile(source_buf)
  end, { buffer = buf, silent = true, desc = "Toggle mobile/desktop HTML viewport" })

  return buf
end

local function open_preview(mode, source_buf)
  source_buf = resolve_source_buf(source_buf)
  if not is_valid_buf(source_buf) then
    return
  end

  local prev = sessions[source_buf]
  local width = prev and prev.width or DEFAULT_VIEWPORT.width
  local height = prev and prev.height or DEFAULT_VIEWPORT.height
  if prev then
    cleanup_session(source_buf, true)
  end

  local source_win = vim.api.nvim_get_current_win()
  local preview_buf = create_preview_buf(source_buf)
  local win

  if mode == "float" then
    local editor_w = vim.o.columns
    local editor_h = vim.o.lines - vim.o.cmdheight
    local win_w = math.max(40, math.floor(editor_w * 0.85))
    local win_h = math.max(15, math.floor(editor_h * 0.85))
    win = vim.api.nvim_open_win(preview_buf, true, {
      relative = "editor",
      width = win_w,
      height = win_h,
      row = math.floor((editor_h - win_h) / 2),
      col = math.floor((editor_w - win_w) / 2),
      style = "minimal",
      border = "rounded",
      title = (" HTML Preview (%dx%d) "):format(width, height),
      title_pos = "center",
    })
    vim.keymap.set("n", "<Esc>", function()
      cleanup_session(source_buf, true)
    end, { buffer = preview_buf, silent = true, desc = "Close HTML preview" })
  else
    vim.cmd("botright vsplit")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, preview_buf)
    vim.wo[win].number = false
    vim.wo[win].relativenumber = false
    vim.wo[win].signcolumn = "no"
    vim.wo[win].foldcolumn = "0"
    vim.wo[win].cursorline = false
    if is_valid_win(source_win) then
      vim.api.nvim_set_current_win(source_win)
    end
  end

  ---@type HtmlPreviewSession
  local session = {
    source_buf = source_buf,
    preview_buf = preview_buf,
    win = win,
    mode = mode,
    width = width,
    height = height,
    seq = 0,
  }
  sessions[source_buf] = session
  update_float_title(session)
  render_session(session)
end

function M.toggle_split(bufnr)
  local source_buf = resolve_source_buf(bufnr)
  local session = sessions[source_buf]
  if session and session.mode == "split" and is_valid_win(session.win) then
    cleanup_session(source_buf, true)
    return
  end
  open_preview("split", source_buf)
end

function M.toggle_float(bufnr)
  local source_buf = resolve_source_buf(bufnr)
  local session = sessions[source_buf]
  if session and session.mode == "float" and is_valid_win(session.win) then
    cleanup_session(source_buf, true)
    return
  end
  open_preview("float", source_buf)
end

function M.refresh(bufnr)
  local source_buf = resolve_source_buf(bufnr)
  local session = sessions[source_buf]
  if not session or not is_valid_win(session.win) then
    open_preview("split", source_buf)
    return
  end
  render_session(session)
end

function M.close(bufnr)
  local source_buf = resolve_source_buf(bufnr)
  cleanup_session(source_buf, true)
end

function M.set_viewport(width, height, bufnr)
  width = tonumber(width)
  height = tonumber(height)
  if not width or not height or width < 200 or height < 200 then
    vim.notify("Usage: :HtmlPreview size <width>=200+ <height>=200+", vim.log.levels.WARN)
    return
  end
  local source_buf = resolve_source_buf(bufnr)
  local session = sessions[source_buf]
  if not session then
    open_preview("split", source_buf)
    session = sessions[source_buf]
  end
  if not session then
    return
  end
  session.width = math.floor(width)
  session.height = math.floor(height)
  render_session(session)
end

function M.toggle_mobile(bufnr)
  local source_buf = resolve_source_buf(bufnr)
  local session = sessions[source_buf]
  if not session then
    return
  end
  if session.width == MOBILE_VIEWPORT.width and session.height == MOBILE_VIEWPORT.height then
    session.width = DEFAULT_VIEWPORT.width
    session.height = DEFAULT_VIEWPORT.height
  else
    session.width = MOBILE_VIEWPORT.width
    session.height = MOBILE_VIEWPORT.height
  end
  vim.notify(("HTML preview viewport: %dx%d"):format(session.width, session.height))
  render_session(session)
end

function M.open_browser(bufnr)
  local source_buf = resolve_source_buf(bufnr)
  if not is_valid_buf(source_buf) then
    return
  end
  local path = vim.api.nvim_buf_get_name(source_buf)
  if path == "" or vim.fn.filereadable(path) ~= 1 then
    vim.notify("Save the HTML file before opening in browser", vim.log.levels.WARN)
    return
  end
  vim.ui.open(path)
end

function M.setup()
  if setup_done then
    return
  end
  setup_done = true

  vim.api.nvim_create_autocmd("BufWritePost", {
    group = global_group,
    callback = function(args)
      local session = sessions[args.buf]
      if session and is_valid_win(session.win) then
        render_session(session)
      end
    end,
  })

  vim.api.nvim_create_autocmd("BufWipeout", {
    group = global_group,
    callback = function(args)
      if sessions[args.buf] then
        cleanup_session(args.buf, true)
      elseif is_preview_buf(args.buf) then
        cleanup_session(vim.b[args.buf].html_preview_source_buf, false)
      end
    end,
  })

  vim.api.nvim_create_autocmd("WinClosed", {
    group = global_group,
    callback = function(args)
      local closed = tonumber(args.match)
      if not closed then
        return
      end
      for source_buf, session in pairs(sessions) do
        if session.win == closed then
          cleanup_session(source_buf, false)
          break
        end
      end
    end,
  })

  vim.api.nvim_create_user_command("HtmlPreview", function(opts)
    local parts = opts.fargs
    local sub = parts[1] or "split"
    if sub == "split" then
      M.toggle_split()
    elseif sub == "float" then
      M.toggle_float()
    elseif sub == "refresh" then
      M.refresh()
    elseif sub == "close" then
      M.close()
    elseif sub == "browser" then
      M.open_browser()
    elseif sub == "mobile" then
      M.set_viewport(MOBILE_VIEWPORT.width, MOBILE_VIEWPORT.height)
    elseif sub == "desktop" then
      M.set_viewport(DEFAULT_VIEWPORT.width, DEFAULT_VIEWPORT.height)
    elseif sub == "size" then
      M.set_viewport(parts[2], parts[3])
    else
      vim.notify("Unknown HtmlPreview subcommand: " .. sub, vim.log.levels.WARN)
    end
  end, {
    nargs = "*",
    desc = "Preview HTML as terminal image via Chromium + snacks.image",
    complete = function(arg_lead, cmdline)
      local tokens = vim.split(cmdline, "%s+", { trimempty = true })
      if #tokens <= 2 then
        return vim.tbl_filter(function(item)
          return vim.startswith(item, arg_lead)
        end, { "split", "float", "refresh", "close", "browser", "mobile", "desktop", "size" })
      end
      return {}
    end,
  })
end

return M
