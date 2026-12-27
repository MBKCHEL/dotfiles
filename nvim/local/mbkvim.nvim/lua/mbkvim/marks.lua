local picker = require("mbkvim.picker")
local project = require("mbkvim.project")

local M = {}

local config = {
  storage = vim.fs.joinpath(vim.fn.stdpath("state"), "mbkvim-marks.json"),
  markers = nil,
  keymaps = {
    toggle = "<leader>mm",
    list = "<leader>ml",
  },
}

local cache

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "mbkvim.marks" })
end

local function load()
  if cache then
    return cache
  end

  cache = {}
  if vim.fn.filereadable(config.storage) == 1 then
    local lines = vim.fn.readfile(config.storage)
    local ok, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
    if ok and type(decoded) == "table" then
      cache = decoded
    end
  end
  return cache
end

local function save()
  local dir = vim.fs.dirname(config.storage)
  if dir and dir ~= "" then
    vim.fn.mkdir(dir, "p")
  end
  local ok, encoded = pcall(vim.json.encode, load())
  if not ok then
    notify("Failed to save marks: " .. tostring(encoded), vim.log.levels.ERROR)
    return
  end
  local tmp = config.storage .. ".tmp"
  if vim.fn.writefile({ encoded }, tmp) ~= 0 then
    notify("Failed to write marks file: " .. config.storage, vim.log.levels.ERROR)
    return
  end
  vim.fn.rename(tmp, config.storage)
end

local function path_for(root)
  local marks = load()[root]
  if not marks then
    marks = {}
    load()[root] = marks
  end
  return marks
end

local function find_index(list, path)
  for i, value in ipairs(list) do
    if value == path then
      return i
    end
  end
  return nil
end

local function normalize_path(path)
  return vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
end

local function current_path()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" then
    return nil
  end
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or name:match("^%a[%w+.-]*://") then
    return nil
  end
  return normalize_path(name)
end

function M.toggle()
  local path = current_path()
  if not path then
    notify("Current buffer is not a file", vim.log.levels.WARN)
    return
  end

  local root = project.root(config.markers)
  local marks = path_for(root)
  local idx = find_index(marks, path)
  local rel = project.relative(path, root)

  if idx then
    table.remove(marks, idx)
    save()
    notify("Unpinned: " .. rel)
  else
    table.insert(marks, path)
    save()
    notify("Pinned: " .. rel)
  end
end

function M.list()
  local root = project.root(config.markers)
  local marks = path_for(root)
  if #marks == 0 then
    notify("No pinned files in this project", vim.log.levels.INFO)
    return
  end

  local items = {}
  for _, path in ipairs(marks) do
    local missing = vim.fn.filereadable(path) == 0
    local label = project.relative(path, root)
    if missing then
      label = label .. " (missing)"
    end
    items[#items + 1] = { label = label, path = path }
  end

  local function open(item, command)
    if vim.fn.filereadable(item.path) == 0 then
      notify("File not found: " .. item.path, vim.log.levels.WARN)
      return
    end
    vim.cmd((command or "edit") .. " " .. vim.fn.fnameescape(item.path))
  end

  picker.open({
    title = "Marks — " .. project.name(root),
    items = items,
    footer = "Enter open  s split  d delete  q close",
    on_select = function(item)
      open(item)
    end,
    actions = {
      s = function(item)
        open(item, "vsplit")
      end,
      d = function(item)
        local list = path_for(root)
        local idx = find_index(list, item.path)
        if idx then
          table.remove(list, idx)
          save()
          notify("Unpinned: " .. project.relative(item.path, root))
        end
      end,
    },
  })
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})
  if config.storage:sub(1, 2) == "~/" then
    config.storage = vim.fn.expand(config.storage)
  end

  if config.keymaps then
    if config.keymaps.toggle then
      vim.keymap.set("n", config.keymaps.toggle, M.toggle, { desc = "Pin/unpin current file" })
    end
    if config.keymaps.list then
      vim.keymap.set("n", config.keymaps.list, M.list, { desc = "Open pinned files" })
    end
  end

  vim.api.nvim_create_user_command("MbkMarks", M.list, { desc = "Open pinned files" })
  vim.api.nvim_create_user_command("MbkMarkToggle", M.toggle, { desc = "Pin/unpin current file" })
end

return M
