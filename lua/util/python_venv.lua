local M = {}

local util = require("util")
M.env_state = {
  root = nil,
  vars = {},
  previous = {},
  added_paths = {},
}

local root_markers = {
  "pyproject.toml",
  "setup.py",
  "setup.cfg",
  "tox.ini",
  "pytest.ini",
  "requirements.txt",
}

local function normalize(path)
  if not path or path == "" then
    return nil
  end

  return vim.fs.normalize(path)
end

local function active_python()
  local ok, venv_selector = pcall(require, "venv-selector")
  if not ok then
    return nil
  end

  return venv_selector.python()
end

local function active_venv()
  local ok, venv_selector = pcall(require, "venv-selector")
  if not ok then
    return nil
  end

  return venv_selector.venv()
end

local function python_root(bufnr)
  bufnr = bufnr or 0
  local name = vim.api.nvim_buf_get_name(bufnr)

  if name ~= "" then
    local root = vim.fs.find(root_markers, {
      path = vim.fs.dirname(name),
      upward = true,
    })[1]

    if root then
      return vim.fs.dirname(root)
    end
  end

  return util.get_root(bufnr)
end

local function env_name_default()
  local venv = active_venv()
  if venv and venv ~= "" then
    return vim.fs.basename(venv)
  end

  return ".venv"
end

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function unquote(value)
  if #value >= 2 then
    local first = value:sub(1, 1)
    local last = value:sub(-1)
    if (first == '"' and last == '"') or (first == "'" and last == "'") then
      value = value:sub(2, -2)
    end
  end

  value = value:gsub("\\n", "\n")
  value = value:gsub('\\"', '"')
  value = value:gsub("\\'", "'")
  value = value:gsub("\\\\", "\\")
  return value
end

local function parse_env_line(line)
  line = trim(line)
  if line == "" or vim.startswith(line, "#") then
    return nil
  end

  if vim.startswith(line, "export ") then
    line = trim(line:sub(8))
  end

  local key, value = line:match("^([%a_][%w_]*)%s*=%s*(.*)$")
  if not key then
    return nil
  end

  value = trim(value)
  if value == "" then
    return key, ""
  end

  return key, unquote(value)
end

local function read_env_file(path)
  local lines = vim.fn.readfile(path)
  local vars = {}

  for _, line in ipairs(lines) do
    local key, value = parse_env_line(line)
    if key then
      vars[key] = value
    end
  end

  return vars
end

local function clear_loaded_env()
  for key, value in pairs(M.env_state.vars) do
    if vim.env[key] == value then
      local previous = M.env_state.previous[key]
      vim.env[key] = previous ~= false and previous or nil
    end
  end

  if next(M.env_state.added_paths) then
    local paths = vim.split(vim.env.PATH or "", ":", { plain = true })
    paths = vim.tbl_filter(function(path)
      return not M.env_state.added_paths[path]
    end, paths)
    vim.env.PATH = table.concat(paths, ":")
  end

  M.env_state.root = nil
  M.env_state.vars = {}
  M.env_state.previous = {}
  M.env_state.added_paths = {}
end

local function extend_path(value)
  local inherited = vim.env.PATH or ""
  value = value
    :gsub("%${PATH}", function()
      return inherited
    end)
    :gsub("%$([%a_][%w_]*)", function(key)
      return key == "PATH" and inherited or "$" .. key
    end)

  local paths = vim.split(inherited, ":", { plain = true })
  local seen = {}
  for _, path in ipairs(paths) do
    seen[path] = true
  end
  for _, path in ipairs(vim.split(value, ":", { plain = true })) do
    if path ~= "" and not seen[path] then
      paths[#paths + 1] = path
      seen[path] = true
      M.env_state.added_paths[path] = true
    end
  end
  vim.env.PATH = table.concat(paths, ":")
end

function M.apply_project_env(bufnr)
  bufnr = bufnr or 0
  local root = python_root(bufnr)
  local env_file = root and normalize(root .. "/.env") or nil

  clear_loaded_env()

  -- The selected env may have been an added .env PATH entry in the previous
  -- project. Cleanup must not remove the newly selected interpreter's bin dir.
  local python = active_python()
  if python and python ~= "" then
    local bin = vim.fs.dirname(python)
    local paths = vim.split(vim.env.PATH or "", ":", { plain = true })
    paths = vim.tbl_filter(function(path)
      return path ~= bin
    end, paths)
    table.insert(paths, 1, bin)
    vim.env.PATH = table.concat(paths, ":")
  end

  if not env_file or vim.fn.filereadable(env_file) ~= 1 then
    return false
  end

  local vars = read_env_file(env_file)
  local extra_path = vars.PATH
  vars.PATH = nil
  for key, value in pairs(vars) do
    M.env_state.previous[key] = vim.env[key] or false
    vim.env[key] = value
  end
  if extra_path then
    extend_path(extra_path)
  end

  M.env_state.root = root
  M.env_state.vars = vars
  return true
end

local function validate_env_name(name)
  if not name or name == "" then
    return nil, "Venv name is required"
  end

  if name == "." or name == ".." or vim.startswith(name, "/") or name:find("\\") or name:find("/") then
    return nil, "Use a local venv name like .venv or .venv-py312"
  end

  return name
end

local function env_path(root, name)
  return normalize(root .. "/" .. name)
end

local function venv_backup_path(path)
  return path .. ".recreate-backup"
end

local function is_venv(path)
  local stat = vim.uv.fs_lstat(path)
  local config = vim.uv.fs_lstat(path .. "/pyvenv.cfg")
  local python = vim.uv.fs_lstat(path .. "/bin/python")
  return stat
    and stat.type == "directory"
    and config
    and config.type == "file"
    and python
    and (python.type == "file" or python.type == "link")
end

local function is_safe_child(root, path)
  root = normalize(root)
  path = normalize(path)
  if not root or not path or root == path then
    return false
  end

  local prefix = root:sub(-1) == "/" and root or (root .. "/")
  return path:sub(1, #prefix) == prefix
end

local function open_terminal(argv, cwd, title, on_exit)
  vim.cmd("botright 12split")
  vim.cmd("enew")

  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].bufhidden = "wipe"

  if title and title ~= "" then
    pcall(vim.api.nvim_buf_set_name, buf, "python://" .. title)
  end

  local job = vim.fn.termopen(argv, {
    cwd = cwd,
    on_exit = function(_, code)
      vim.schedule(function()
        if code == 0 then
          vim.notify(title .. " finished")
        else
          vim.notify(title .. " failed (" .. code .. ")", vim.log.levels.ERROR)
        end

        if on_exit then
          on_exit(code)
        end
      end)
    end,
  })
  assert(job > 0, "Could not start " .. title)

  vim.cmd("startinsert")
end

local function activate_env(path)
  local python = path .. "/bin/python"
  if vim.fn.filereadable(python) ~= 1 then
    vim.notify("No python executable in " .. path, vim.log.levels.ERROR)
    return
  end

  require("venv-selector").activate_from_path(python, "venv")
end

local function parse_create_args(opts)
  local args = opts.fargs or {}
  local name = args[1] or opts.name or env_name_default()
  local python = opts.python or table.concat(vim.list_slice(args, 2), " ")

  if python == "" then
    python = "python3"
  end

  return name, python
end

function M.select()
  vim.cmd("VenvSelect")
end

function M.create(opts)
  opts = opts or {}

  local root = python_root(0)
  if not root then
    vim.notify("No Python project root found", vim.log.levels.ERROR)
    return
  end

  local name, python = parse_create_args(opts)
  local validated, err = validate_env_name(name)
  if not validated then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  name = validated

  if vim.fn.executable(python) ~= 1 then
    vim.notify("Python executable not found: " .. python, vim.log.levels.ERROR)
    return
  end

  local path = env_path(root, name)
  if not is_safe_child(root, path) then
    vim.notify("Refusing to create venv outside project root", vim.log.levels.ERROR)
    return
  end

  if vim.uv.fs_lstat(venv_backup_path(path)) then
    vim.notify("Venv recreation backup exists: " .. venv_backup_path(path), vim.log.levels.ERROR)
    return
  end

  if vim.uv.fs_lstat(path) then
    vim.notify("Venv already exists: " .. name, vim.log.levels.WARN)
    return
  end

  vim.fn.mkdir(vim.fs.dirname(path), "p")
  open_terminal({ python, "-m", "venv", path }, root, "python-venv-create", function(code)
    if code == 0 then
      activate_env(path)
      vim.notify("Created and activated " .. name)
    end
  end)
end

function M.recreate(opts)
  opts = opts or {}

  local root = python_root(0)
  if not root then
    vim.notify("No Python project root found", vim.log.levels.ERROR)
    return
  end

  local name, python = parse_create_args(opts)
  local validated, err = validate_env_name(name)
  if not validated then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  name = validated

  if vim.fn.executable(python) ~= 1 then
    vim.notify("Python executable not found: " .. python, vim.log.levels.ERROR)
    return
  end

  local path = env_path(root, name)
  if not is_safe_child(root, path) then
    vim.notify("Refusing to recreate venv outside project root", vim.log.levels.ERROR)
    return
  end

  if not is_venv(path) then
    vim.notify("Refusing to recreate a path that is not a Python venv: " .. path, vim.log.levels.ERROR)
    return
  end

  local executable = vim.fn.exepath(python)
  local real_path = vim.uv.fs_realpath(path) or path
  local executable_dir = vim.fs.dirname(executable)
  if is_safe_child(real_path, (vim.uv.fs_realpath(executable_dir) or executable_dir) .. "/" .. vim.fs.basename(executable)) then
    executable = vim.uv.fs_realpath(executable)
    if not executable or is_safe_child(real_path, executable) then
      vim.notify("Choose a base Python executable outside " .. path, vim.log.levels.ERROR)
      return
    end
  end

  -- Build at the final path so venv scripts and activation files get the right prefix.
  local backup = venv_backup_path(path)
  local created, mkdir_err = vim.uv.fs_mkdir(backup, 448)
  if not created then
    vim.notify("Cannot reserve venv backup " .. backup .. ": " .. mkdir_err, vim.log.levels.ERROR)
    return
  end
  local original = backup .. "/original"
  local moved, move_err = vim.uv.fs_rename(path, original)
  if not moved then
    vim.uv.fs_rmdir(backup)
    vim.notify("Cannot back up venv " .. path .. ": " .. move_err, vim.log.levels.ERROR)
    return
  end

  local function finish(code)
    if code == 0 and is_venv(path) and vim.fn.executable(path .. "/bin/python") == 1 then
      if vim.fn.delete(backup, "rf") ~= 0 then
        vim.notify("Could not remove venv backup " .. backup, vim.log.levels.WARN)
      end
      activate_env(path)
      vim.notify("Recreated and activated " .. name)
      return
    end

    local ok, restore_err = true, nil
    if vim.uv.fs_lstat(path) then
      ok, restore_err = vim.uv.fs_rename(path, backup .. "/failed")
    end
    if ok then
      ok, restore_err = vim.uv.fs_rename(original, path)
    end
    if not ok then
      vim.notify("Cannot restore venv. Original is at " .. original .. ": " .. restore_err, vim.log.levels.ERROR)
      return
    end
    if vim.fn.delete(backup, "rf") ~= 0 then
      vim.notify("Could not remove venv backup " .. backup, vim.log.levels.WARN)
    end
    vim.notify("Venv recreation failed. Restored " .. path, vim.log.levels.ERROR)
  end

  local started, start_err = pcall(open_terminal, { executable, "-m", "venv", path }, root, "python-venv-recreate", finish)
  if not started then
    vim.notify(tostring(start_err), vim.log.levels.ERROR)
    finish(-1)
  end
end

function M.install(opts)
  opts = opts or {}

  local python = active_python()
  if not python or python == "" then
    vim.notify("Select or create a Python venv first", vim.log.levels.ERROR)
    return
  end

  local root = python_root(0) or util.get_root()
  local requirements = root and normalize(root .. "/requirements.txt") or nil
  local args = opts.args or ""
  local argv = { python, "-m", "pip", "install" }

  if args == "" then
    if requirements and vim.fn.filereadable(requirements) == 1 then
      vim.list_extend(argv, { "-r", requirements })
    else
      vim.list_extend(argv, { "-e", root })
    end
  else
    vim.list_extend(argv, vim.split(args, "%s+", { trimempty = true }))
  end

  open_terminal(argv, root, "python-venv-install", function(code)
    if code == 0 then
      local ok, venv_selector = pcall(require, "venv-selector")
      if ok then
        venv_selector.restart_lsp_servers()
      end
    end
  end)
end

function M.prompt_create()
  vim.ui.input({ prompt = "Venv name: ", default = env_name_default() }, function(name)
    if not name or name == "" then
      return
    end

    vim.ui.input({ prompt = "Base python: ", default = "python3" }, function(python)
      if not python or python == "" then
        return
      end

      M.create({ name = name, python = python })
    end)
  end)
end

function M.prompt_recreate()
  vim.ui.input({ prompt = "Recreate venv: ", default = env_name_default() }, function(name)
    if not name or name == "" then
      return
    end

    vim.ui.input({ prompt = "Base python: ", default = "python3" }, function(python)
      if not python or python == "" then
        return
      end

      M.recreate({ name = name, python = python })
    end)
  end)
end

function M.prompt_install()
  vim.ui.input({ prompt = "pip install args (empty = project deps): " }, function(args)
    if args == nil then
      return
    end

    M.install({ args = args })
  end)
end

function M.show_env()
  local lines = {
    "Python: " .. (active_python() or "not selected"),
    ".env: " .. (M.env_state.root and (M.env_state.root .. "/.env") or "not loaded"),
    "",
  }
  for _, key in ipairs(vim.fn.sort(vim.tbl_keys(M.env_state.vars))) do
    lines[#lines + 1] = key .. "=" .. vim.inspect(vim.env[key])
  end
  -- PATH is merged during loading and is not stored in env_state.vars.
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Effective PATH=" .. (vim.env.PATH or "")
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Python environment" })
end

function M.register_commands()
  local command_names = {
    "PythonVenvSelect",
    "PythonVenvCreate",
    "PythonVenvRecreate",
    "PythonVenvInstall",
  }

  for _, name in ipairs(command_names) do
    pcall(vim.api.nvim_del_user_command, name)
  end

  vim.api.nvim_create_user_command("PythonVenvSelect", function()
    M.select()
  end, { desc = "Select Python venv" })

  vim.api.nvim_create_user_command("PythonVenvCreate", function(opts)
    M.create(opts)
  end, {
    desc = "Create Python venv in project root",
    nargs = "*",
  })

  vim.api.nvim_create_user_command("PythonVenvRecreate", function(opts)
    M.recreate(opts)
  end, {
    desc = "Recreate Python venv in project root",
    nargs = "*",
  })

  vim.api.nvim_create_user_command("PythonVenvInstall", function(opts)
    M.install({ args = opts.args })
  end, {
    desc = "Install dependencies into active Python venv",
    nargs = "*",
  })
end

return M
