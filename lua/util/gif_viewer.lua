-- Animated GIF viewer for Neovim buffers using Kitty Graphics Protocol
-- animation frames (a=t / a=f / a=a) and Unicode placeholders (U=1).

local M = {}

local uv = vim.uv or vim.loop
local ns = vim.api.nvim_create_namespace("custom_gif_viewer")
local global_group = vim.api.nvim_create_augroup("custom_gif_viewer", { clear = true })
local cache_root = vim.fn.stdpath("cache") .. "/gif-viewer"

local PLACEHOLDER = vim.fn.nr2char(0x10EEEE)
local CHUNK_SIZE = 4096
local MAX_RESIZE = "960x720>"
local DEFAULT_DELAY_MS = 100
local NVIM_ID_BITS = 10
local ID_BASE = 0x2000 -- disjoint from snacks.image (starts at 30)
local ID_MASK = 0x1FFF -- 0x2000..0x3FFF (8192 unique IDs per nvim instance)

-- stylua: ignore
local diacritics = vim.split(
  "0305,030D,030E,0310,0312,033D,033E,033F,0346,034A,034B,034C,0350,0351,0352,0357,035B,0363,0364,0365,0366,0367,0368,0369,036A,036B,036C,036D,036E,036F,0483,0484,0485,0486,0487,0592,0593,0594,0595,0597,0598,0599,059C,059D,059E,059F,05A0,05A1,05A8,05A9,05AB,05AC,05AF,05C4,0610,0611,0612,0613,0614,0615,0616,0617,0657,0658,0659,065A,065B,065D,065E,06D6,06D7,06D8,06D9,06DA,06DB,06DC,06DF,06E0,06E1,06E2,06E4,06E7,06E8,06EB,06EC,0730,0732,0733,0735,0736,073A,073D,073F,0740,0741,0743,0745,0747,0749,074A,07EB,07EC,07ED,07EE,07EF,07F0,07F1,07F3,0816,0817,0818,0819,081B,081C,081D,081E,081F,0820,0821,0822,0823,0825,0826,0827,0829,082A,082B,082C,082D,0951,0953,0954,0F82,0F83,0F86,0F87,135D,135E,135F,17DD,193A,1A17,1A75,1A76,1A77,1A78,1A79,1A7A,1A7B,1A7C,1B6B,1B6D,1B6E,1B6F,1B70,1B71,1B72,1B73,1CD0,1CD1,1CD2,1CDA,1CDB,1CE0,1DC0,1DC1,1DC3,1DC4,1DC5,1DC6,1DC7,1DC8,1DC9,1DCB,1DCC,1DD1,1DD2,1DD3,1DD4,1DD5,1DD6,1DD7,1DD8,1DD9,1DDA,1DDB,1DDC,1DDD,1DDE,1DDF,1DE0,1DE1,1DE2,1DE3,1DE4,1DE5,1DE6,1DFE,20D0,20D1,20D4,20D5,20D6,20D7,20DB,20DC,20E1,20E7,20E9,20F0,2CEF,2CF0,2CF1,2DE0,2DE1,2DE2,2DE3,2DE4,2DE5,2DE6,2DE7,2DE8,2DE9,2DEA,2DEB,2DEC,2DED,2DEE,2DEF,2DF0,2DF1,2DF2,2DF3,2DF4,2DF5,2DF6,2DF7,2DF8,2DF9,2DFA,2DFB,2DFC,2DFD,2DFE,2DFF,A66F,A67C,A67D,A6F0,A6F1,A8E0,A8E1,A8E2,A8E3,A8E4,A8E5,A8E6,A8E7,A8E8,A8E9,A8EA,A8EB,A8EC,A8ED,A8EE,A8EF,A8F0,A8F1,AAB0,AAB2,AAB3,AAB7,AAB8,AABE,AABF,AAC1,FE20,FE21,FE22,FE23,FE24,FE25,FE26,10A0F,10A38,1D185,1D186,1D187,1D188,1D189,1D1AA,1D1AB,1D1AC,1D1AD,1D242,1D243,1D244",
  ","
)

---@type table<number, string>
local positions = setmetatable({}, {
  __index = function(t, k)
    local hex = diacritics[k]
    if not hex then
      return ""
    end
    t[k] = vim.fn.nr2char(tonumber(hex, 16))
    return t[k]
  end,
})

local WIN_OPTIONS = {
  wrap = false,
  number = false,
  relativenumber = false,
  cursorline = false,
  cursorcolumn = false,
  signcolumn = "no",
  foldcolumn = "0",
  list = false,
  spell = false,
  statuscolumn = "",
}

local next_local_id = 0
local next_placement_id = 1000
local nvim_id = 0
local setup_done = false

---@class GifViewerSession
---@field buf number
---@field file string
---@field img_id number
---@field placement_id number
---@field augroup number
---@field seq number
---@field frames string[]
---@field delays number[]
---@field width number
---@field height number
---@field uploaded boolean
---@field playing boolean
---@field user_paused boolean
---@field current_frame number
---@field last_cols? number
---@field last_rows? number
---@field jobs vim.SystemObj[]
---@field saved_wo table<number, table<string, any>>
---@field resize_timer? uv.uv_timer_t

---@type table<number, GifViewerSession>
local sessions = {}

local function is_valid_buf(buf)
  return type(buf) == "number" and vim.api.nvim_buf_is_valid(buf)
end

local function is_valid_win(win)
  return type(win) == "number" and vim.api.nvim_win_is_valid(win)
end

local function alloc_img_id()
  local bit = require("bit")
  if nvim_id == 0 then
    local pid = vim.fn.getpid()
    nvim_id = bit.band(bit.bxor(pid, bit.rshift(pid, 5), bit.rshift(pid, NVIM_ID_BITS)), 0x3FF)
  end
  next_local_id = (next_local_id + 1) % (ID_MASK + 1)
  return bit.bor(bit.lshift(nvim_id, 24 - NVIM_ID_BITS), ID_BASE + next_local_id)
end

local function alloc_placement_id()
  next_placement_id = next_placement_id + 1
  return next_placement_id
end

local function get_terminal()
  require("snacks")
  return require("snacks.image.terminal")
end

local function get_image_util()
  require("snacks")
  return require("snacks.image.util")
end

local function resolve_magick()
  for _, bin in ipairs({ "magick", "convert" }) do
    local path = vim.fn.exepath(bin)
    if path ~= "" then
      return bin, path
    end
  end
  return nil, nil
end

local function gif_wins(buf)
  local wins = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_valid_win(win) and vim.api.nvim_win_get_buf(win) == buf then
      wins[#wins + 1] = win
    end
  end
  return wins
end

local function apply_win_options(session, wins)
  for _, win in ipairs(wins) do
    if not session.saved_wo[win] then
      local saved = {}
      for opt, _ in pairs(WIN_OPTIONS) do
        saved[opt] = vim.wo[win][opt]
      end
      session.saved_wo[win] = saved
    end
    for opt, val in pairs(WIN_OPTIONS) do
      pcall(function()
        vim.wo[win][opt] = val
      end)
    end
  end
end

local function restore_win_options(session, win)
  local saved = session.saved_wo[win]
  if not saved then
    return
  end
  session.saved_wo[win] = nil
  if not is_valid_win(win) then
    return
  end
  for opt, val in pairs(saved) do
    pcall(function()
      vim.wo[win][opt] = val
    end)
  end
end

local function set_buf_lines(buf, lines)
  if not is_valid_buf(buf) then
    return
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
end

local function show_message(buf, lines)
  if not is_valid_buf(buf) then
    return
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  set_buf_lines(buf, lines)
end

local function kill_jobs(session)
  for _, job in ipairs(session.jobs) do
    pcall(function()
      job:kill(15)
    end)
  end
  session.jobs = {}
end

local function stop_timer(session)
  if session.resize_timer then
    pcall(function()
      session.resize_timer:stop()
      session.resize_timer:close()
    end)
    session.resize_timer = nil
  end
end

local function send_png(action, params, png_path)
  local terminal = get_terminal()
  local env = terminal.env()
  if not env.remote then
    local req = vim.tbl_extend("force", {
      a = action,
      t = "f",
      f = 100,
      data = vim.base64.encode(png_path),
    }, params)
    terminal.request(req)
    return
  end

  local fd = io.open(png_path, "rb")
  if not fd then
    return
  end
  local raw = fd:read("*a")
  fd:close()
  local encoded = vim.base64.encode(raw)
  local offset = 1
  while offset <= #encoded do
    local chunk = encoded:sub(offset, offset + CHUNK_SIZE - 1)
    local first = offset == 1
    offset = offset + CHUNK_SIZE
    local last = offset > #encoded
    if first then
      local req = vim.tbl_extend("force", {
        a = action,
        t = "d",
        f = 100,
        m = last and 0 or 1,
        data = chunk,
      }, params)
      terminal.request(req)
    else
      terminal.request({
        m = last and 0 or 1,
        data = chunk,
      })
    end
    uv.sleep(1)
  end
end

local function status_line(session)
  local name = vim.fs.basename(session.file)
  local count = #session.frames
  local dims = session.width > 0 and session.height > 0 and ("%dx%d"):format(session.width, session.height) or ""
  if count <= 1 then
    return (" ■ %s %s  [r] reload  [q] close"):format(name, dims)
  end
  if session.playing then
    return (" ▶ %s (%s · %d frames)  [p] pause  [h/l] step  [r] restart  [q] close"):format(name, dims, count)
  end
  return (" ⏸ %s (%s · frame %d/%d)  [p] play  [h/l] step  [r] restart  [q] close"):format(name, dims, session.current_frame, count)
end

local function upload_frames(session)
  if session.uploaded or #session.frames == 0 then
    return
  end
  local terminal = get_terminal()
  session.uploaded = true

  -- Frame 1 is the base image transmitted with a=t.
  send_png("t", { i = session.img_id }, session.frames[1])

  if #session.frames > 1 then
    -- Set delay (gap in ms) for frame 1.
    terminal.request({
      a = "a",
      i = session.img_id,
      r = 1,
      z = session.delays[1] or DEFAULT_DELAY_MS,
    })

    -- Upload subsequent coalesced frames with replacement composition (X=1).
    for idx = 2, #session.frames do
      send_png("f", {
        i = session.img_id,
        z = session.delays[idx] or DEFAULT_DELAY_MS,
        X = 1,
      }, session.frames[idx])
    end

    if not session.user_paused then
      terminal.request({
        a = "a",
        i = session.img_id,
        s = 3,
        v = 1,
      })
      session.playing = true
    end
  end
end

local function render(session, force_placement)
  if not is_valid_buf(session.buf) or #session.frames == 0 then
    return
  end

  local wins = gif_wins(session.buf)
  if #wins == 0 then
    if session.uploaded and session.playing and #session.frames > 1 then
      get_terminal().request({ a = "a", i = session.img_id, s = 1 })
      session.playing = false
    end
    return
  end

  apply_win_options(session, wins)

  if not session.uploaded then
    upload_frames(session)
  elseif #session.frames > 1 and not session.playing and not session.user_paused then
    get_terminal().request({ a = "a", i = session.img_id, s = 3, v = 1 })
    session.playing = true
  end

  local max_w, max_h = vim.o.columns, vim.o.lines
  for _, win in ipairs(wins) do
    max_w = math.min(max_w, vim.api.nvim_win_get_width(win))
    max_h = math.min(max_h, vim.api.nvim_win_get_height(win))
  end

  -- Reserve one row for the status/controls footer.
  local avail_w = math.max(1, max_w)
  local avail_h = math.max(1, max_h - 1)

  local fitted = get_image_util().fit(session.frames[1], { width = avail_w, height = avail_h })
  local fit_w, fit_h = fitted.width, fitted.height
  if not (fit_w == fit_w) or fit_w == math.huge or fit_w < 1 or not (fit_h == fit_h) or fit_h == math.huge or fit_h < 1 then
    local dw, dh = 9, 18
    local img_w = math.max(1, math.ceil((session.width > 0 and session.width or 64) / dw))
    local img_h = math.max(1, math.ceil((session.height > 0 and session.height or 64) / dh))
    local scale = math.min(1, avail_w / img_w, avail_h / img_h)
    fit_w = math.max(1, math.floor(img_w * scale + 0.5))
    fit_h = math.max(1, math.floor(img_h * scale + 0.5))
  end
  local cols = math.min(#diacritics, math.max(1, math.floor(fit_w)))
  local rows = math.min(#diacritics, math.max(1, math.floor(fit_h)))

  if force_placement or session.last_cols ~= cols or session.last_rows ~= rows then
    session.last_cols = cols
    session.last_rows = rows
    get_terminal().request({
      a = "p",
      U = 1,
      i = session.img_id,
      p = session.placement_id,
      C = 1,
      c = cols,
      r = rows,
    })
  end

  local hl = "GifViewerImage" .. session.img_id
  vim.api.nvim_set_hl(0, hl, {
    fg = session.img_id,
    sp = session.placement_id,
    bg = "none",
    nocombine = true,
  })

  local grid = {}
  for r = 1, rows do
    local row_chars = {}
    local row_diacritic = positions[r]
    for c = 1, cols do
      row_chars[#row_chars + 1] = PLACEHOLDER
      row_chars[#row_chars + 1] = row_diacritic
      row_chars[#row_chars + 1] = positions[c]
    end
    grid[#grid + 1] = table.concat(row_chars)
  end

  set_buf_lines(session.buf, { "" })
  vim.api.nvim_buf_clear_namespace(session.buf, ns, 0, -1)

  local virt_lines = {}
  for r = 2, rows do
    virt_lines[#virt_lines + 1] = { { grid[r], hl } }
  end
  virt_lines[#virt_lines + 1] = { { status_line(session), "Comment" } }

  vim.api.nvim_buf_set_extmark(session.buf, ns, 0, 0, {
    virt_text = { { grid[1], hl } },
    virt_text_pos = "overlay",
    virt_lines = virt_lines,
    undo_restore = false,
    strict = false,
  })

  for _, win in ipairs(wins) do
    vim.api.nvim_win_call(win, function()
      vim.fn.winrestview({ topline = 1, lnum = 1, col = 0, leftcol = 0 })
    end)
  end
end

local function schedule_render(session, force_placement)
  stop_timer(session)
  local timer = uv.new_timer()
  if not timer then
    vim.schedule(function()
      render(session, force_placement)
    end)
    return
  end
  session.resize_timer = timer
  timer:start(
    20,
    0,
    vim.schedule_wrap(function()
      stop_timer(session)
      if sessions[session.buf] == session then
        render(session, force_placement)
      end
    end)
  )
end

local function cleanup_session(buf)
  local session = sessions[buf]
  if not session then
    return
  end
  sessions[buf] = nil
  kill_jobs(session)
  stop_timer(session)
  pcall(vim.api.nvim_del_augroup_by_id, session.augroup)

  for win, _ in pairs(session.saved_wo) do
    restore_win_options(session, win)
  end

  if session.uploaded then
    local ok, terminal = pcall(get_terminal)
    if ok then
      terminal.request({ a = "d", d = "i", i = session.img_id, p = session.placement_id })
      terminal.request({ a = "d", d = "i", i = session.img_id })
    end
  end

  if is_valid_buf(buf) then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  end
end

local function parse_delays(stdout)
  local delays = {}
  for line in (stdout or ""):gmatch("[^\r\n]+") do
    local ticks = tonumber(vim.trim(line)) or 0
    -- GIF delays are in centiseconds (1/100s); <= 10ms defaults to 100ms per browser convention.
    delays[#delays + 1] = ticks <= 1 and DEFAULT_DELAY_MS or (ticks * 10)
  end
  return delays
end

local function cache_dir_for(file)
  local real = uv.fs_realpath(file) or file
  local stat = uv.fs_stat(real)
  if not stat then
    return nil
  end
  local key = table.concat({
    real,
    tostring(stat.mtime.sec),
    tostring(stat.mtime.nsec),
    tostring(stat.size),
    MAX_RESIZE,
    "v1",
  }, ":")
  return cache_root .. "/" .. vim.fn.sha256(key)
end

local function read_cache(dir)
  local meta_path = dir .. "/meta.json"
  if vim.fn.filereadable(meta_path) ~= 1 then
    return nil
  end
  local ok_read, lines = pcall(vim.fn.readfile, meta_path)
  if not ok_read or #lines == 0 then
    return nil
  end
  local ok_dec, meta = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not ok_dec or type(meta) ~= "table" or type(meta.frames) ~= "table" or #meta.frames == 0 then
    return nil
  end
  local frames = {}
  for _, name in ipairs(meta.frames) do
    local full = dir .. "/" .. name
    if vim.fn.filereadable(full) ~= 1 then
      return nil
    end
    frames[#frames + 1] = full
  end
  return {
    frames = frames,
    delays = type(meta.delays) == "table" and meta.delays or {},
    width = tonumber(meta.width) or 0,
    height = tonumber(meta.height) or 0,
  }
end

local function extract_frames(session, force_refresh, on_done)
  local dir = cache_dir_for(session.file)
  if not dir then
    on_done(nil, "Cannot stat GIF file: " .. session.file)
    return
  end

  if not force_refresh then
    local cached = read_cache(dir)
    if cached then
      on_done(cached)
      return
    end
  end

  local magick_bin = resolve_magick()
  if not magick_bin then
    on_done(nil, "ImageMagick (`magick` or `convert`) is required to decode GIF frames.")
    return
  end

  pcall(vim.fn.delete, dir, "rf")
  vim.fn.mkdir(dir, "p")

  local seq = session.seq
  local identify_cmd = magick_bin == "magick" and { "magick", "identify", "-format", "%T\n", session.file }
    or { "identify", "-format", "%T\n", session.file }

  local job1 = vim.system(identify_cmd, { text = true }, function(res1)
    vim.schedule(function()
      if sessions[session.buf] ~= session or session.seq ~= seq then
        return
      end
      local delays = res1.code == 0 and parse_delays(res1.stdout) or {}

      local out_pattern = dir .. "/frame_%05d.png"
      local extract_cmd = {
        magick_bin,
        session.file,
        "-coalesce",
        "-resize",
        MAX_RESIZE,
        out_pattern,
      }

      local job2 = vim.system(extract_cmd, { text = true }, function(res2)
        vim.schedule(function()
          if sessions[session.buf] ~= session or session.seq ~= seq then
            return
          end
          if res2.code ~= 0 then
            on_done(nil, "Failed to decode GIF frames:\n" .. vim.trim(res2.stderr or res2.stdout or ""))
            return
          end

          local entries = vim.fn.globpath(dir, "frame_*.png", false, true)
          table.sort(entries)
          if #entries == 0 then
            on_done(nil, "ImageMagick produced no frames for: " .. session.file)
            return
          end

          while #delays < #entries do
            delays[#delays + 1] = DEFAULT_DELAY_MS
          end

          local ok_dim, dim = pcall(get_image_util().dim, entries[1])
          local width = ok_dim and dim.width or 0
          local height = ok_dim and dim.height or 0

          local rel_frames = {}
          for _, full in ipairs(entries) do
            rel_frames[#rel_frames + 1] = vim.fs.basename(full)
          end

          local meta_json = vim.json.encode({
            frames = rel_frames,
            delays = delays,
            width = width,
            height = height,
          })
          local tmp_meta = dir .. "/meta.json.tmp"
          pcall(vim.fn.writefile, { meta_json }, tmp_meta)
          pcall(uv.fs_rename, tmp_meta, dir .. "/meta.json")

          on_done({
            frames = entries,
            delays = delays,
            width = width,
            height = height,
          })
        end)
      end)
      session.jobs[#session.jobs + 1] = job2
    end)
  end)
  session.jobs[#session.jobs + 1] = job1
end

function M.toggle_play(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local session = sessions[buf]
  if not session or not session.uploaded or #session.frames <= 1 then
    return
  end
  local terminal = get_terminal()
  if session.playing then
    terminal.request({ a = "a", i = session.img_id, s = 1 })
    session.playing = false
    session.user_paused = true
  else
    terminal.request({ a = "a", i = session.img_id, s = 3, v = 1 })
    session.playing = true
    session.user_paused = false
  end
  render(session, false)
end

function M.step_frame(buf, delta)
  buf = buf or vim.api.nvim_get_current_buf()
  local session = sessions[buf]
  if not session or not session.uploaded or #session.frames <= 1 then
    return
  end
  local count = #session.frames
  local next_frame = ((session.current_frame - 1 + delta) % count) + 1
  session.current_frame = next_frame
  session.playing = false
  session.user_paused = true
  get_terminal().request({
    a = "a",
    i = session.img_id,
    s = 1,
    c = next_frame,
  })
  render(session, false)
end

function M.restart(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local session = sessions[buf]
  if not session or not session.uploaded then
    return
  end
  if #session.frames <= 1 then
    M.attach(buf, { force_refresh = true })
    return
  end
  session.current_frame = 1
  session.playing = true
  session.user_paused = false
  get_terminal().request({
    a = "a",
    i = session.img_id,
    c = 1,
    s = 3,
    v = 1,
  })
  render(session, false)
end

function M.close(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  cleanup_session(buf)
  if not is_valid_buf(buf) then
    return
  end
  local ok_util, util = pcall(require, "util")
  if ok_util and type(util.bufremove) == "function" then
    util.bufremove(buf)
  else
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end
end

local function set_buffer_keymaps(buf)
  local function bmap(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = buf, silent = true, nowait = true, desc = desc })
  end

  bmap("p", function()
    M.toggle_play(buf)
  end, "GIF: Play / Pause")

  bmap("l", function()
    M.step_frame(buf, 1)
  end, "GIF: Next frame")
  bmap("<Right>", function()
    M.step_frame(buf, 1)
  end, "GIF: Next frame")

  bmap("h", function()
    M.step_frame(buf, -1)
  end, "GIF: Previous frame")
  bmap("<Left>", function()
    M.step_frame(buf, -1)
  end, "GIF: Previous frame")

  bmap("r", function()
    M.restart(buf)
  end, "GIF: Restart animation")

  bmap("q", function()
    M.close(buf)
  end, "GIF: Close buffer")
end

local function attach_after_detect(buf, opts)
  if not is_valid_buf(buf) then
    return
  end
  opts = opts or {}
  local file = opts.src or vim.api.nvim_buf_get_name(buf)
  if file == "" or vim.fn.filereadable(file) ~= 1 then
    show_message(buf, { "# GIF Viewer", "", "- File not found: `" .. file .. "`" })
    return
  end

  local env = get_terminal().env()
  if not env.supported then
    show_message(buf, {
      "# GIF Viewer",
      "",
      "- **file**: `" .. file .. "`",
      "- Terminal does not support the Kitty graphics protocol.",
    })
    return
  end

  if not env.placeholders then
    -- Terminal supports Kitty graphics without Unicode placeholders: fall back to static snacks.image.
    local ok, snacks_buf = pcall(require, "snacks.image.buf")
    if ok then
      snacks_buf.attach(buf, { src = file })
    end
    return
  end

  cleanup_session(buf)

  vim.bo[buf].filetype = "gif"
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
  vim.bo[buf].swapfile = false
  vim.bo[buf].undofile = false
  vim.b[buf].snacks_indent = false

  local img_id = alloc_img_id()
  local augroup = vim.api.nvim_create_augroup("custom_gif_viewer_" .. img_id, { clear = true })

  ---@type GifViewerSession
  local session = {
    buf = buf,
    file = file,
    img_id = img_id,
    placement_id = alloc_placement_id(),
    augroup = augroup,
    seq = 1,
    frames = {},
    delays = {},
    width = 0,
    height = 0,
    uploaded = false,
    playing = false,
    user_paused = false,
    current_frame = 1,
    jobs = {},
    saved_wo = {},
  }
  sessions[buf] = session

  set_buffer_keymaps(buf)

  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
    group = augroup,
    buffer = buf,
    callback = function()
      schedule_render(session, false)
    end,
  })

  vim.api.nvim_create_autocmd("BufWinLeave", {
    group = augroup,
    buffer = buf,
    callback = function()
      local win = vim.api.nvim_get_current_win()
      restore_win_options(session, win)
      vim.schedule(function()
        if sessions[buf] == session and #gif_wins(buf) == 0 then
          if session.uploaded and session.playing and #session.frames > 1 then
            get_terminal().request({ a = "a", i = session.img_id, s = 1 })
            session.playing = false
          end
        end
      end)
    end,
  })

  vim.api.nvim_create_autocmd({ "WinResized", "VimResized" }, {
    group = augroup,
    callback = function()
      if #gif_wins(buf) > 0 then
        schedule_render(session, true)
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "BufWipeout", "BufUnload", "BufDelete" }, {
    group = augroup,
    buffer = buf,
    once = true,
    callback = function()
      cleanup_session(buf)
    end,
  })

  show_message(buf, { "Loading GIF: " .. vim.fs.basename(file) .. " …" })

  extract_frames(session, opts.force_refresh == true, function(result, err)
    if sessions[buf] ~= session then
      return
    end
    if not result then
      show_message(buf, {
        "# GIF Viewer Error",
        "",
        "- **file**: `" .. file .. "`",
        "",
        tostring(err),
      })
      return
    end

    session.frames = result.frames
    session.delays = result.delays
    session.width = result.width
    session.height = result.height
    session.current_frame = 1
    render(session, true)
  end)
end

---@param buf? number
---@param opts? { src?: string, force_refresh?: boolean }
function M.attach(buf, opts)
  buf = buf or vim.api.nvim_get_current_buf()
  get_terminal().detect(function()
    vim.schedule(function()
      attach_after_detect(buf, opts)
    end)
  end)
end

function M.get_session(buf)
  return sessions[buf or vim.api.nvim_get_current_buf()]
end

function M.setup()
  if setup_done then
    return
  end
  setup_done = true

  vim.filetype.add({
    extension = {
      gif = "gif",
    },
  })

  vim.api.nvim_create_autocmd("BufReadCmd", {
    group = global_group,
    pattern = { "*.gif", "*.GIF" },
    callback = function(ev)
      M.attach(ev.buf)
    end,
  })

  vim.api.nvim_create_autocmd("BufWriteCmd", {
    group = global_group,
    pattern = { "*.gif", "*.GIF" },
    callback = function(ev)
      vim.bo[ev.buf].modified = false
    end,
  })

  vim.api.nvim_create_autocmd("ExitPre", {
    group = global_group,
    once = true,
    callback = function()
      for _, buf in ipairs(vim.tbl_keys(sessions)) do
        cleanup_session(buf)
      end
    end,
  })

  vim.api.nvim_create_user_command("GifReload", function()
    M.attach(vim.api.nvim_get_current_buf(), { force_refresh = true })
  end, { desc = "Reload and re-decode the current GIF buffer" })

  vim.api.nvim_create_user_command("GifTogglePlay", function()
    M.toggle_play(vim.api.nvim_get_current_buf())
  end, { desc = "Toggle play/pause in the current GIF buffer" })
end

M._internal = {
  parse_delays = parse_delays,
  alloc_img_id = alloc_img_id,
}

return M
