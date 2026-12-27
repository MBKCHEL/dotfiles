local picker = require("mbkvim.picker")
local project = require("mbkvim.project")

local M = {}

local config = {
  markers = nil,
  keymap = "<leader>bb",
}

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "mbkvim.buffers" })
end

local function label_for(info, root, current)
  local buf = info.bufnr
  local name = info.name or ""
  local label

  if name == "" then
    label = "[No Name]"
  elseif vim.bo[buf].buftype ~= "" then
    label = name
  else
    label = project.relative(name, root)
  end

  if vim.bo[buf].modified then
    label = label .. " [+]"
  end
  if buf == current then
    label = label .. " (current)"
  end

  return label
end

function M.list()
  local root = project.root(config.markers)
  local current = vim.api.nvim_get_current_buf()
  local infos = vim.fn.getbufinfo({ buflisted = 1 })
  if #infos == 0 then
    notify("No listed buffers", vim.log.levels.INFO)
    return
  end

  local items = {}
  for _, info in ipairs(infos) do
    items[#items + 1] = {
      label = label_for(info, root, current),
      bufnr = info.bufnr,
    }
  end

  local function open(item, vertical)
    if not vim.api.nvim_buf_is_valid(item.bufnr) then
      notify("Buffer is no longer valid", vim.log.levels.WARN)
      return
    end
    if vertical then
      vim.cmd("vsplit")
    end
    vim.api.nvim_win_set_buf(0, item.bufnr)
  end

  local function delete(item)
    if not vim.api.nvim_buf_is_valid(item.bufnr) then
      return
    end
    if vim.bo[item.bufnr].modified then
      notify("Save or discard changes before deleting the buffer", vim.log.levels.WARN)
      return
    end
    local ok, err = pcall(vim.api.nvim_buf_delete, item.bufnr, { force = false })
    if not ok then
      notify("Could not delete buffer: " .. tostring(err), vim.log.levels.WARN)
    end
  end

  picker.open({
    title = "Buffers",
    items = items,
    footer = "Enter open  s vsplit  d delete  q close",
    on_select = function(item)
      open(item)
    end,
    actions = {
      s = function(item)
        open(item, true)
      end,
      d = delete,
    },
  })
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})

  if config.keymap then
    vim.keymap.set("n", config.keymap, M.list, { desc = "Browse buffers" })
  end
  vim.api.nvim_create_user_command("MbkBuffers", M.list, { desc = "Browse open buffers" })
end

return M
