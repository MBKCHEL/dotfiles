local picker = require("mbkvim.picker")
local project = require("mbkvim.project")

local M = {}

local config = {
  markers = nil,
  keymap = "<leader>rr",
  use_toggleterm = true,
  custom_file = ".mbktasks.json",
}

local max_auto_tasks = 24

local make_priority = {
  "build",
  "test",
  "check",
  "lint",
  "fmt",
  "format",
  "run",
  "install",
  "uninstall",
  "clean",
  "distclean",
  "mrproper",
  "help",
  "docs",
  "doc",
  "config",
  "menuconfig",
  "oldconfig",
  "defconfig",
  "modules",
  "modules_prepare",
  "modules_install",
  "prepare",
  "kernelrelease",
  "kernelversion",
  "rust-analyzer",
  "rustfmt",
  "rustfmtcheck",
  "rusttest",
  "rustdoc",
  "rustavailable",
  "kselftest",
  "dtbs",
  "headers",
  "headers_install",
  "compile_commands.json",
  "coccicheck",
}

local make_rank = {}
for i, name in ipairs(make_priority) do
  make_rank[name] = i
end

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "mbkvim.tasks" })
end

local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

local function read_json(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not decoded_ok or type(data) ~= "table" then
    return nil
  end
  return data
end

local function add_task(tasks, seen, label, cmd)
  local key = cmd or label
  if seen[key] then
    return
  end
  seen[key] = true
  tasks[#tasks + 1] = { label = label, cmd = cmd or label }
end

local function custom_tasks(root, tasks, seen)
  local filename = config.custom_file or ".mbktasks.json"
  local path = vim.fs.joinpath(root, filename)
  if not exists(path) then
    return
  end

  local data = read_json(path)
  if not data then
    notify("Could not parse " .. filename, vim.log.levels.WARN)
    return
  end

  local function add_entry(item)
    if type(item) == "string" then
      if item ~= "" then
        add_task(tasks, seen, item, item)
      end
      return
    end
    if type(item) ~= "table" then
      return
    end
    local cmd = item.cmd or item.command
    if type(cmd) ~= "string" or cmd == "" then
      return
    end
    local label = item.label or item.name or cmd
    if type(label) ~= "string" or label == "" then
      label = cmd
    end
    add_task(tasks, seen, label, cmd)
  end

  local list = data.tasks
  if type(list) ~= "table" and #data > 0 then
    list = data
  end

  if type(list) == "table" then
    for _, item in ipairs(list) do
      add_entry(item)
    end

    local names = {}
    for label, cmd in pairs(list) do
      if type(label) == "string" and type(cmd) == "string" then
        names[#names + 1] = label
      end
    end
    table.sort(names)
    for _, label in ipairs(names) do
      add_task(tasks, seen, label, list[label])
    end
    return
  end

  local names = {}
  for label, cmd in pairs(data) do
    if type(label) == "string" and type(cmd) == "string" then
      names[#names + 1] = label
    end
  end
  table.sort(names)
  for _, label in ipairs(names) do
    add_task(tasks, seen, label, data[label])
  end
end

local function cargo_tasks(root, tasks, seen)
  if not exists(vim.fs.joinpath(root, "Cargo.toml")) then
    return
  end
  for _, cmd in ipairs({
    "cargo check",
    "cargo build",
    "cargo test",
    "cargo clippy --all-targets",
    "cargo run",
    "cargo fmt",
  }) do
    add_task(tasks, seen, cmd, cmd)
  end
end

local function nix_tasks(root, tasks, seen)
  if not exists(vim.fs.joinpath(root, "flake.nix")) then
    return
  end
  for _, cmd in ipairs({
    "nix flake check",
    "nix build",
    "nix develop",
  }) do
    add_task(tasks, seen, cmd, cmd)
  end
end

local function go_tasks(root, tasks, seen)
  if not exists(vim.fs.joinpath(root, "go.mod")) then
    return
  end
  for _, cmd in ipairs({
    "go build ./...",
    "go test ./...",
    "go vet ./...",
    "go run .",
  }) do
    add_task(tasks, seen, cmd, cmd)
  end
end

local function just_tasks(root, tasks, seen)
  local justfile
  for _, name in ipairs({ "justfile", "Justfile", ".justfile" }) do
    local path = vim.fs.joinpath(root, name)
    if vim.fn.filereadable(path) == 1 then
      justfile = path
      break
    end
  end
  if not justfile then
    return
  end

  add_task(tasks, seen, "just", "just")
  local ok, lines = pcall(vim.fn.readfile, justfile)
  if not ok then
    return
  end

  for _, line in ipairs(lines) do
    if #tasks >= max_auto_tasks then
      break
    end
    local cleaned = line:gsub("%s*#.*$", "")
    if not cleaned:find(":=", 1, true) then
      local target = cleaned:match("^([%a_][%w_%-]*)[^:]*:%s*$")
      if target then
        local cmd = "just " .. target
        add_task(tasks, seen, cmd, cmd)
      end
    end
  end
end

local function make_tasks(root, tasks, seen)
  local makefile
  for _, name in ipairs({ "Makefile", "makefile", "GNUmakefile" }) do
    local path = vim.fs.joinpath(root, name)
    if vim.fn.filereadable(path) == 1 then
      makefile = path
      break
    end
  end
  if not makefile then
    return
  end

  add_task(tasks, seen, "make", "make")
  local ok, lines = pcall(vim.fn.readfile, makefile)
  if not ok then
    return
  end

  local candidates = {}
  local seen_targets = {}
  for _, line in ipairs(lines) do
    local target, rest = line:match("^([%w_%-%.]+)[ \t]*:(.*)$")
    if
      target
      and not rest:match("^=")
      and not target:match("^[._]")
      and target ~= "all"
      and not target:match("^[A-Z][A-Z0-9_]*$")
      and not seen_targets[target]
    then
      seen_targets[target] = true
      candidates[#candidates + 1] = { name = target, index = #candidates + 1 }
    end
  end

  table.sort(candidates, function(a, b)
    local rank_a = make_rank[a.name] or math.huge
    local rank_b = make_rank[b.name] or math.huge
    if rank_a ~= rank_b then
      return rank_a < rank_b
    end
    return a.index < b.index
  end)

  for _, candidate in ipairs(candidates) do
    if #tasks >= max_auto_tasks then
      break
    end
    local cmd = "make " .. candidate.name
    add_task(tasks, seen, cmd, cmd)
  end
end

local function package_tasks(root, tasks, seen)
  local path = vim.fs.joinpath(root, "package.json")
  if not exists(path) then
    return
  end
  local data = read_json(path)
  if not data or type(data.scripts) ~= "table" then
    return
  end

  local names = {}
  for name in pairs(data.scripts) do
    if type(name) == "string" then
      names[#names + 1] = name
    end
  end
  table.sort(names)
  for _, name in ipairs(names) do
    local cmd = "npm run " .. name
    add_task(tasks, seen, cmd, cmd)
  end
end

function M.detect(root)
  root = root or project.root(config.markers)
  local tasks = {}
  local seen = {}

  custom_tasks(root, tasks, seen)
  cargo_tasks(root, tasks, seen)
  nix_tasks(root, tasks, seen)
  go_tasks(root, tasks, seen)
  just_tasks(root, tasks, seen)
  make_tasks(root, tasks, seen)
  package_tasks(root, tasks, seen)

  return tasks
end

local shell_words = {
  ["and"] = true,
  ["or"] = true,
  ["not"] = true,
  ["begin"] = true,
  ["end"] = true,
  ["if"] = true,
  ["else"] = true,
  ["for"] = true,
  ["in"] = true,
  ["while"] = true,
  ["switch"] = true,
  ["case"] = true,
  ["function"] = true,
  ["command"] = true,
  ["builtin"] = true,
  ["exec"] = true,
  ["echo"] = true,
  ["printf"] = true,
  ["cd"] = true,
  ["set"] = true,
  ["export"] = true,
  ["true"] = true,
  ["false"] = true,
  ["test"] = true,
  ["source"] = true,
}

local function missing_command(cmd)
  local first = cmd:match("^%s*(%S+)")
  if not first then
    return nil
  end
  if first:find("[;&|<>$`'\"(){}]") or shell_words[first] then
    return nil
  end
  if first:match("^[%w_+-]+$") and vim.fn.executable(first) == 0 then
    return first
  end
end

function M.run_command(cmd, root)
  root = root or project.root(config.markers)

  local missing = missing_command(cmd)
  if missing then
    notify(
      ("Command '%s' not found in PATH. Install it or add it to PATH."):format(missing),
      vim.log.levels.ERROR
    )
    return
  end

  if config.use_toggleterm ~= false then
    local ok, terminal_mod = pcall(require, "toggleterm.terminal")
    if
      ok
      and type(terminal_mod) == "table"
      and type(terminal_mod.Terminal) == "table"
      and type(terminal_mod.Terminal.new) == "function"
    then
      local started = pcall(function()
        local term = terminal_mod.Terminal:new({
          cmd = cmd,
          dir = root,
          direction = "float",
          hidden = true,
          close_on_exit = false,
          display_name = "mbk: " .. cmd,
        })
        term:toggle()
      end)
      if started then
        return
      end
    end
  end

  vim.cmd("botright new")
  local buf = vim.api.nvim_get_current_buf()
  local ok, job = pcall(vim.fn.termopen, cmd, { cwd = root })
  if not ok or job == 0 then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    notify("Failed to run task: " .. tostring(job), vim.log.levels.ERROR)
    return
  end
  vim.cmd.startinsert()
end

function M.run()
  local root = project.root(config.markers)
  local tasks = M.detect(root)
  if #tasks == 0 then
    notify("No project tasks found", vim.log.levels.INFO)
    return
  end

  picker.open({
    title = "Tasks — " .. project.name(root),
    items = tasks,
    on_select = function(item)
      M.run_command(item.cmd, root)
    end,
  })
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})

  if config.keymap then
    vim.keymap.set("n", config.keymap, M.run, { desc = "Run project task" })
  end
  vim.api.nvim_create_user_command("MbkTask", M.run, { desc = "Run a project task" })
end

return M
