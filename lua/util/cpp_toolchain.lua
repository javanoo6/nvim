local M = {}

local uv = vim.uv
local markers = { ".git", { ".clangd", ".clang-format" }, { "CMakeLists.txt", "compile_commands.json", "compile_flags.txt", "Makefile" } }
local driver = "--query-driver=/usr/bin/cc,/usr/bin/c++,/usr/bin/gcc*,/usr/bin/g++*,/usr/bin/clang*"

local function project(path)
  local directory = vim.fs.dirname(path)
  return vim.fs.root(directory, markers) or directory
end

local function defaults(mode)
  if mode == "docker" then
    return { image = "", mount = "/workspace", build = "build-docker", clangd = "clangd", formatter = "clang-format" }
  end
  return { build = "build", clangd = "clangd", formatter = "clang-format" }
end

local function profile_file(root)
  return vim.fn.stdpath("state") .. "/cpp-toolchains/" .. vim.fn.sha256(root) .. ".json"
end

local function valid(profile)
  if type(profile) ~= "table" then
    return false
  end
  for _, key in ipairs({ "build", "clangd", "formatter" }) do
    if type(profile[key]) ~= "string" or profile[key] == "" then
      return false
    end
  end
  if profile.build:sub(1, 1) == "/" or vim.tbl_contains(vim.split(profile.build, "/", { plain = true }), "..") then
    return false
  end
  return profile.image == nil
    or (
      type(profile.image) == "string"
      and profile.image:match("^[%w][%w%._:/@-]*$") ~= nil
      and type(profile.mount) == "string"
      and profile.mount:match("^/[^,=]+$") ~= nil
      and vim.fs.normalize(profile.mount) == profile.mount
    )
end

local function profile_for(root)
  local path = profile_file(root)
  if vim.fn.filereadable(path) == 1 then
    local ok, profile = pcall(vim.json.decode, table.concat(vim.fn.readfile(path), "\n"))
    if ok and valid(profile) then
      return profile
    end
  end
  return defaults()
end

local function save_profile(root, profile)
  local path = profile_file(root)
  if not profile then
    return vim.fn.delete(path) == 0 or vim.fn.filereadable(path) == 0
  end
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local temporary = path .. "." .. vim.fn.getpid()
  local ok, result = pcall(vim.fn.writefile, { vim.json.encode(profile) }, temporary)
  if ok and result == 0 and uv.fs_rename(temporary, path) then
    return true
  end
  vim.fn.delete(temporary)
  return false
end

local function docker(root, profile, executable, read_only)
  local user = uv.os_get_passwd()
  return {
    "docker",
    "run",
    "--rm",
    "--pull=never",
    "-i",
    "--user",
    user.uid .. ":" .. user.gid,
    "--env",
    "HOME=/tmp",
    "--volume",
    root .. ":" .. profile.mount .. (read_only and ":ro" or ""),
    "--workdir",
    profile.mount,
    "--entrypoint",
    executable,
    profile.image,
  }
end

local function relative_file(root, filename)
  return vim.fs.relpath(root, filename) or filename
end

local function clangd_command(root)
  local profile = profile_for(root)
  local args = { "--background-index", "--clang-tidy", "--log=error", driver }
  local build_path = root .. "/" .. profile.build
  if profile.image and profile.mount ~= root then
    args[#args + 1] = "--path-mappings=" .. root .. "=" .. profile.mount
  end
  if vim.fn.filereadable(build_path .. "/compile_commands.json") == 1 then
    args[#args + 1] = "--compile-commands-dir=" .. (profile.mount or root) .. "/" .. profile.build
  end
  local argv = profile.image and docker(root, profile, profile.clangd) or { profile.clangd }
  return vim.list_extend(argv, args), profile
end

function M.formatter()
  return {
    inherit = "clang-format",
    command = function(_, ctx)
      local profile = profile_for(project(ctx.filename))
      return profile.image and "docker" or profile.formatter
    end,
    prepend_args = function(_, ctx)
      local root = project(ctx.filename)
      local profile = profile_for(root)
      if profile.image then
        local args = docker(root, profile, profile.formatter, true)
        table.remove(args, 1)
        return args
      end
    end,
    args = function(_, ctx)
      local root = project(ctx.filename)
      local profile = profile_for(root)
      local filename = profile.image and (profile.mount .. "/" .. relative_file(root, ctx.filename)) or ctx.filename
      return { "-assume-filename", filename }
    end,
    range_args = function(self, ctx)
      local first, last = require("conform.util").get_offsets_from_range(ctx.buf, ctx.range)
      return vim.list_extend(self:args(ctx), { "--offset", tostring(first), "--length", tostring(last - first) })
    end,
  }
end

local function root_for_buffer(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  return path ~= "" and vim.bo[buf].buftype == "" and project(path) or nil
end

local function reuse_client(client, config)
  return not client:is_stopped() and client.name == config.name and client.root_dir == config.root_dir
end

local function restart(root)
  for _, client in ipairs(vim.lsp.get_clients({ name = "clangd", _uninitialized = true })) do
    if client.root_dir == root then
      client:stop()
    end
  end
  local config = vim.deepcopy(vim.lsp.config.clangd)
  config.root_dir = root
  local cmd = clangd_command(root)
  if vim.fn.executable(cmd[1]) == 0 then
    return
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.tbl_contains(config.filetypes, vim.bo[buf].filetype) and root_for_buffer(buf) == root then
      vim.lsp.start(config, { bufnr = buf, reuse_client = reuse_client })
    end
  end
end

local function notify(message, level)
  vim.notify(message, level, { title = "C/C++ toolchain" })
end

local function edit_profile(profile, done)
  local fields = {}
  if profile.image then
    fields = { { "image", "Local Docker image" }, { "mount", "Project path in container" } }
  end
  vim.list_extend(fields, {
    { "build", "Build/compile database directory (project-relative)" },
    { "clangd", "clangd executable" },
    { "formatter", "clang-format executable" },
  })

  local function ask(index)
    local field = fields[index]
    if not field then
      if valid(profile) then
        done(profile)
      else
        notify("Enter a valid image, absolute container mount, relative build directory, and executable names.", vim.log.levels.ERROR)
      end
      return
    end
    vim.ui.input({ prompt = field[2] .. ": ", default = profile[field[1]] }, function(value)
      if value then
        profile[field[1]] = vim.trim(value)
        ask(index + 1)
      end
    end)
  end

  ask(1)
end

local function pick(root)
  local current = profile_for(root)
  local choices = { "Use host defaults", "Configure host toolchain", "Configure Docker toolchain" }
  local function apply(profile)
    if not save_profile(root, profile) then
      notify("Unable to save " .. profile_file(root), vim.log.levels.ERROR)
      return
    end
    restart(root)
    local selected = profile_for(root)
    notify((selected.image or "Host") .. " · " .. selected.build)
  end
  vim.ui.select(choices, { prompt = "C/C++ toolchain (" .. (current.image or "Host") .. ")" }, function(_, index)
    if index == 1 then
      apply(nil)
    elseif index == 2 then
      edit_profile(current.image and defaults() or current, apply)
    elseif index == 3 then
      edit_profile(current.image and current or defaults("docker"), apply)
    end
  end)
end

function M.setup()
  vim.lsp.config("clangd", {
    root_dir = function(buf, on_dir)
      local root = root_for_buffer(buf)
      if root then
        local cmd = clangd_command(root)
        if vim.fn.executable(cmd[1]) == 1 then
          on_dir(root)
        end
      end
    end,
    cmd = function(dispatchers, config)
      return vim.lsp.rpc.start(clangd_command(config.root_dir), dispatchers, { cwd = config.root_dir })
    end,
    reuse_client = reuse_client,
  })
  vim.lsp.enable("clangd")

  local function current_root()
    local cwd = vim.fn.getcwd()
    return root_for_buffer(0) or vim.fs.root(cwd, markers) or cwd
  end

  vim.api.nvim_create_user_command("CppToolchain", function()
    pick(current_root())
  end, { desc = "Choose C/C++ toolchain for this project" })

  vim.api.nvim_create_user_command("CppToolchainInfo", function()
    local root = current_root()
    local argv, profile = clangd_command(root)
    local database = root .. "/" .. profile.build .. "/compile_commands.json"
    local found = vim.fn.filereadable(database) == 1
    local lines = {
      root,
      "clangd: " .. table.concat(argv, " "),
      "Formatter: " .. profile.formatter,
      "Compile database: " .. database .. (found and "" or " (missing)"),
    }
    notify(table.concat(lines, "\n"))
  end, { desc = "Show C/C++ toolchain and compile database" })
end

return M
