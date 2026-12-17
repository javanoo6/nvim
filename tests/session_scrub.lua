-- Actual auto-session save/restore lifecycle, with disposable session files.
local repo = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(repo)
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/lazy/auto-session")
vim.opt.runtimepath:append(vim.fn.stdpath("data") .. "/lazy/bufferline.nvim")
local root = vim.fn.tempname()
local sessions = root .. "/sessions"
vim.fn.mkdir(sessions, "p")
local scrub = require("util.session_scrub")
local auto = require("auto-session")
local spec = require("plugins.sessions")
local opts = vim.deepcopy(spec.opts)
opts.root_dir = sessions
opts.auto_save, opts.auto_restore = false, false
opts.git_use_branch_name, opts.git_auto_restore_on_branch_change = false, false
opts.session_lens = { load_on_setup = false }
spec.config(nil, opts)
local passed = 0
local function equal(actual, expected, label)
  assert(vim.deep_equal(actual, expected), label .. "\nactual: " .. vim.inspect(actual) .. "\nexpected: " .. vim.inspect(expected))
  passed = passed + 1
end
local readfile, writefile = vim.fn.readfile, vim.fn.writefile
local reads, writes = {}, {}
vim.fn.readfile = function(path, ...)
  if path:match("%.vim$") then
    reads[path] = (reads[path] or 0) + 1
  end
  return readfile(path, ...)
end
vim.fn.writefile = function(lines, path, ...)
  local target = path:gsub("%.tmp%.%d+%.%d+$", "")
  if target:match("%.vim$") then
    writes[target] = (writes[target] or 0) + 1
  end
  return writefile(lines, path, ...)
end
local function run()
  local dirty = {
    "let g:session_scrub_marker = 1",
    "setlocal includeformatexpr=bad",
    "let &winminheight = s:save_winminheight",
    "let &winminwidth = s:save_winminwidth",
  }
  local active = sessions .. "/active space %.vim"
  local other = sessions .. "/unused.vim"
  writefile(dirty, active)
  writefile(dirty, other)
  scrub.scrub(active)
  equal(readfile(active), { dirty[1] }, "Invalid option and both orphaned restores removed")
  equal(reads[active], 1, "Only active file read")
  equal(reads[other], nil, "Unrelated legacy session never read")
  equal(readfile(other), dirty, "Unused legacy session remains untouched")
  equal(writes[active], 1, "Changed file written once")
  scrub.scrub(active)
  equal(reads[active], 2, "Next scrub inspects only active file")
  equal(writes[active], 1, "Clean file not rewritten")
  local valid = sessions .. "/valid.vim"
  local valid_lines = {
    "let s:save_winminheight = &winminheight",
    "let s:save_winminwidth = &winminwidth",
    "let &winminheight = s:save_winminheight",
    "let &winminwidth = s:save_winminwidth",
    '" keep everything else',
  }
  writefile(valid_lines, valid)
  scrub.scrub(valid)
  equal(readfile(valid), valid_lines, "Paired restores and valid contents preserved")
  equal(writes[valid], nil, "Valid file not rewritten")
  local outside = root .. "/outside.vim"
  writefile(dirty, outside)
  scrub.scrub(outside)
  equal(reads[outside], nil, "Files outside managed root ignored")
  equal(readfile(outside), dirty, "Unmanaged file untouched")
  scrub.scrub("")
  scrub.scrub(sessions .. "/missing.vim")
  equal(reads[sessions .. "/missing.vim"], nil, "Missing file skipped")
  -- SourcePre repairs the exact old file before Vim reads its invalid lines.
  writefile(dirty, active)
  vim.cmd.source(vim.fn.fnameescape(active))
  equal(vim.g.session_scrub_marker, 1, "SourcePre repairs before source executes")
  equal(readfile(active), { dirty[1] }, "SourcePre cleans exact managed source path")
  equal(reads[other], nil, "SourcePre does not scan unrelated sessions")
  -- Newly generated saved sessions use v:this_session, including special names.
  local user_post_save = opts.post_save_cmds[1]
  require("auto-session.config").post_save_cmds = {
    function()
      local generated = readfile(vim.v.this_session)
      generated[#generated + 1] = "setlocal includeformatexpr=bad"
      writefile(generated, vim.v.this_session)
    end,
    user_post_save,
  }
  local buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(buf)
  local source = root .. "/Example.lua"
  writefile({ "return 1" }, source)
  vim.api.nvim_buf_set_name(buf, source)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "return 1" })
  vim.bo.modified = false
  equal(auto.save_session("manual % name [branch]", { show_message = false }), true, "Actual auto-session save succeeds")
  local saved = vim.v.this_session
  equal(vim.fs.dirname(saved), sessions, "Saved path belongs to fixture")
  equal(table.concat(readfile(saved), "\n"):find("includeformatexpr", 1, true), nil, "Post-save cleans newly generated session")
  equal(reads[other], nil, "Saving does not read unrelated sessions")
  -- Old damage is repaired just in time during an actual plugin restore.
  local saved_lines = readfile(saved)
  saved_lines[#saved_lines + 1] = "setlocal includeformatexpr=bad"
  saved_lines[#saved_lines + 1] = "let &winminheight = s:save_winminheight"
  saved_lines[#saved_lines + 1] = "let &winminwidth = s:save_winminwidth"
  -- Real mksession saves these variables, so remove their declarations to
  -- produce the historical orphaned restore failure deliberately.
  saved_lines = vim.tbl_filter(function(line)
    return not line:match("^let s:save_winmin")
  end, saved_lines)
  writefile(saved_lines, saved)
  vim.cmd.cd(vim.fn.fnameescape(root))
  equal(auto.restore_session_file(saved, { show_message = false }), true, "Actual auto-session restore succeeds after repair")
  equal(table.concat(readfile(saved), "\n"):find("includeformatexpr", 1, true), nil, "Restore cleans legacy option")
  equal(reads[other], nil, "Restoring does not scan old history")
  equal(vim.v.this_session, saved, "Restore uses intended named session")
  local before = writes[saved]
  scrub.scrub(saved)
  equal(writes[saved], before, "Repaired session remains untouched on next scrub")
  -- Trailing tail from concurrent mksession! overwrites is truncated at the canonical footer.
  local trailing_corrupt = readfile(saved)
  trailing_corrupt[#trailing_corrupt + 1] = "inhighlight="
  trailing_corrupt[#trailing_corrupt + 1] = "let s:save_winminheight = &winminheight"
  trailing_corrupt[#trailing_corrupt + 1] = "unlet SessionLoad"
  trailing_corrupt[#trailing_corrupt + 1] = '" vim: set ft=vim :'
  writefile(trailing_corrupt, saved)
  equal(auto.restore_session_file(saved, { show_message = false }), true, "Corrupted trailing tail restores cleanly")
  local repaired = readfile(saved)
  equal(repaired[#repaired], '" vim: set ft=vim :', "Repaired session ends with canonical footer")
  equal(table.concat(repaired, "\n"):find("inhighlight=", 1, true), nil, "Trailing garbage removed from session")
  -- Save lock is cleaned up after save_session and recovers from stale lock directories.
  local save_lock = sessions .. "/.save.lock"
  equal(vim.uv.fs_stat(save_lock), nil, "Save lock removed after save")
  assert(vim.uv.fs_mkdir(save_lock, 448))
  local stale = os.time() - 60
  assert(vim.uv.fs_utime(save_lock, stale, stale))
  equal(auto.save_session("manual % name [branch]", { show_message = false }), true, "Save recovers from stale lock")
  equal(vim.uv.fs_stat(save_lock), nil, "Recovered save lock cleaned up")
  -- A failed write must not pretend the session was repaired.
  writefile(dirty, active)
  local tracking_write = vim.fn.writefile
  vim.fn.writefile = function()
    return -1
  end
  local ok = pcall(scrub.scrub, active)
  vim.fn.writefile = tracking_write
  equal(ok, false, "Repair write failures surface")
  -- Corrupted session ShaDa warns, removes the bad file, and still restores.
  local shada = saved .. ".shada"
  local shada_bytes = readfile(shada, "b")
  assert(#shada_bytes > 0, "Saved session produced a ShaDa file")
  local truncated = table.concat(shada_bytes, "\n")
  writefile({ truncated:sub(1, math.max(1, #truncated - 8)) }, shada, "b")
  local warnings = {}
  local orig_notify = vim.notify
  vim.notify = function(msg, level)
    if level == vim.log.levels.WARN then
      warnings[#warnings + 1] = msg
    end
  end
  local restore_ok = auto.restore_session_file(saved, { show_message = false })
  vim.notify = orig_notify
  equal(restore_ok, true, "Corrupted ShaDa does not abort session restore")
  equal(auto.restore_in_progress, false, "restore_in_progress cleared after ShaDa recovery")
  equal(require("auto-session.config").save_and_restore_shada, true, "save_and_restore_shada restored after retry")
  equal(vim.fn.filereadable(shada), 0, "Corrupted managed ShaDa file removed")
  equal(#warnings, 1, "Corrupted ShaDa emits one warning")
  equal(warnings[1]:find("removed", 1, true) ~= nil, true, "Warning reports ShaDa removal")
  -- If deletion fails, restore still succeeds without looping.
  writefile({ truncated:sub(1, math.max(1, #truncated - 8)) }, shada, "b")
  warnings = {}
  local orig_delete = vim.fn.delete
  vim.fn.delete = function(path, ...)
    if path == shada then
      return -1
    end
    return orig_delete(path, ...)
  end
  vim.notify = function(msg, level)
    if level == vim.log.levels.WARN then
      warnings[#warnings + 1] = msg
    end
  end
  local kept_ok = auto.restore_session_file(saved, { show_message = false })
  vim.fn.delete = orig_delete
  vim.notify = orig_notify
  equal(kept_ok, true, "Corrupted ShaDa still restores when deletion fails")
  equal(auto.restore_in_progress, false, "restore_in_progress cleared when deletion fails")
  equal(require("auto-session.config").save_and_restore_shada, true, "save_and_restore_shada restored when deletion fails")
  equal(vim.fn.filereadable(shada), 1, "Unremovable ShaDa file stays on disk")
  equal(#warnings, 1, "Unremovable ShaDa emits one warning")
  equal(warnings[1]:find("kept", 1, true) ~= nil, true, "Warning reports ShaDa kept")
end
local ok, err = xpcall(run, debug.traceback)
vim.fn.readfile, vim.fn.writefile = readfile, writefile
vim.api.nvim_clear_autocmds({ group = "custom_session_scrub" })
require("auto-session.config").auto_save = false
vim.cmd.cd(vim.fn.fnameescape(repo))
vim.fn.delete(root, "rf")
assert(ok, err)
print("Session scrub: " .. passed .. " assertions passed")
