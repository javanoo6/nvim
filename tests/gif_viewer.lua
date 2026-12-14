-- Run: nvim --headless -u NONE -i NONE -l tests/gif_viewer.lua
-- Verifies GIF frame decoding, Kitty Graphics Protocol animation sequences,
-- Unicode placeholders, EN/RU keymaps, write protection, and cleanup.

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root)
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/lazy/snacks.nvim")

vim.env.SNACKS_KITTY = "1"

local snacks_term = require("snacks.image.terminal")
snacks_term._terminal = { terminal = "kitty", version = "0.51.1" }
snacks_term._env = nil

local sent = {}
vim.api.nvim_ui_send = function(data)
  sent[#sent + 1] = data
end

local function flush_sent()
  local out = table.concat(sent)
  sent = {}
  return out
end

local checks = 0
local function check(cond, msg)
  assert(cond, msg)
  checks = checks + 1
end

local function feed(keys)
  local termcodes = vim.api.nvim_replace_termcodes(keys, true, false, true)
  vim.api.nvim_feedkeys(termcodes, "mx", false)
end

local function run()
  require("util.input").setup()
  local gif_viewer = require("util.gif_viewer")
  gif_viewer.setup()
  gif_viewer.setup() -- idempotent

  -- Unit check delay parsing (centiseconds -> ms, <=10ms -> 100ms).
  local parsed = gif_viewer._internal.parse_delays("20\n50\n0\n1\n")
  check(vim.deep_equal(parsed, { 200, 500, 100, 100 }), "parse_delays should convert centiseconds and clamp <=10ms")

  if vim.fn.executable("magick") == 0 then
    print("SKIP: magick not found")
    return
  end

  local tmpdir = vim.fn.tempname()
  vim.fn.mkdir(tmpdir, "p")
  local gif_path = tmpdir .. "/sample.gif"
  local gen = vim
    .system({
      "magick",
      "-delay",
      "20",
      "-size",
      "64x48",
      "xc:red",
      "-delay",
      "50",
      "-size",
      "64x48",
      "xc:green",
      "-delay",
      "0",
      "-size",
      "64x48",
      "xc:blue",
      "-loop",
      "0",
      gif_path,
    })
    :wait()
  check(gen.code == 0 and vim.fn.filereadable(gif_path) == 1, "Failed to generate test GIF")
  local orig_size = vim.fn.getfsize(gif_path)

  -- Open GIF via BufReadCmd.
  flush_sent()
  vim.cmd("edit " .. vim.fn.fnameescape(gif_path))
  local buf = vim.api.nvim_get_current_buf()

  local ready = vim.wait(5000, function()
    local s = gif_viewer.get_session(buf)
    return s ~= nil and s.uploaded and #s.frames == 3
  end, 20)
  check(ready, "GIF session should decode and upload 3 frames")

  local session = gif_viewer.get_session(buf)
  check(vim.bo[buf].filetype == "gif", "Buffer filetype should be gif")
  check(not vim.bo[buf].modifiable, "Buffer should not be modifiable")
  check(not vim.bo[buf].modified, "Buffer should not be modified")
  check(session.playing, "Multi-frame GIF should start playing")

  local wire = flush_sent()
  local id_pat = "i=" .. session.img_id
  check(wire:find("a=t", 1, true) and wire:find(id_pat, 1, true), "Should upload frame 1 with a=t")
  check(wire:find("a=a", 1, true) and wire:find("r=1", 1, true) and wire:find("z=200", 1, true), "Should set frame 1 gap")
  check(wire:find("a=f", 1, true) and wire:find("X=1", 1, true) and wire:find("z=500", 1, true), "Should upload frame 2")
  check(wire:find("z=100", 1, true), "Should clamp 0-delay frame 3 to 100ms")
  check(wire:find("s=3", 1, true) and wire:find("v=1", 1, true), "Should start infinite animation loop")
  check(wire:find("a=p", 1, true) and wire:find("U=1", 1, true), "Should create virtual placement U=1")

  -- Check Unicode placeholder extmarks.
  local ns = vim.api.nvim_get_namespaces().custom_gif_viewer
  local marks = vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true })
  check(#marks == 1, "Buffer should have placeholder extmark")
  local virt_text = marks[1][4].virt_text[1][1]
  check(virt_text:find(vim.fn.nr2char(0x10EEEE), 1, true) ~= nil, "Extmark should contain Kitty placeholder char")

  -- EN play/pause ('p') and RU play/pause ('з').
  feed("p")
  check(not session.playing and session.user_paused, "'p' should pause playback")
  check(flush_sent():find("s=1", 1, true) ~= nil, "'p' should send s=1 stop")

  feed("з")
  check(session.playing and not session.user_paused, "RU 'з' should resume playback")
  check(flush_sent():find("s=3", 1, true) ~= nil, "RU 'з' should send s=3 play")

  -- EN step forward ('l'), RU step forward ('д'), RU step backward ('р').
  feed("l")
  check(session.current_frame == 2 and not session.playing, "'l' should step to frame 2")
  check(flush_sent():find("c=2", 1, true) ~= nil, "'l' should select frame 2")

  feed("д")
  check(session.current_frame == 3, "RU 'д' should step to frame 3")
  check(flush_sent():find("c=3", 1, true) ~= nil, "RU 'д' should select frame 3")

  feed("р")
  check(session.current_frame == 2, "RU 'р' should step back to frame 2")
  check(flush_sent():find("c=2", 1, true) ~= nil, "RU 'р' should select frame 2")

  -- RU restart ('к').
  feed("к")
  check(session.current_frame == 1 and session.playing, "RU 'к' should restart and play")
  local restart_wire = flush_sent()
  check(restart_wire:find("c=1", 1, true) and restart_wire:find("s=3", 1, true), "Restart should send c=1 and s=3")

  -- Write protection: :w must not overwrite the binary GIF.
  vim.cmd("write")
  check(not vim.bo[buf].modified, ":w should keep modified=false")
  check(vim.fn.getfsize(gif_path) == orig_size, ":w must not alter GIF file on disk")

  -- RU close ('й') should delete Kitty image and clean up session.
  feed("й")
  local close_wire = flush_sent()
  check(gif_viewer.get_session(buf) == nil, "RU 'й' should clean up session")
  check(close_wire:find("a=d", 1, true) and close_wire:find("d=i", 1, true), "Close should delete Kitty image")

  vim.fn.delete(tmpdir, "rf")
end

local ok, err = pcall(run)
if not ok then
  vim.api.nvim_err_writeln(tostring(err))
  vim.cmd("cquit 1")
end
print("PASS: " .. checks .. " GIF viewer checks")
vim.cmd("qa!")
