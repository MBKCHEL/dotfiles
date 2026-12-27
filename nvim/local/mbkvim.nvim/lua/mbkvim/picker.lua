local M = {}

local function tail_fit(text, max_width)
  if vim.api.nvim_strwidth(text) <= max_width then
    return text
  end

  local ellipsis = "…"
  local budget = max_width - vim.api.nvim_strwidth(ellipsis)
  if budget <= 0 then
    return ellipsis
  end

  local total = vim.fn.strchars(text)
  for idx = total - 1, 0, -1 do
    local candidate = vim.fn.strcharpart(text, idx)
    if vim.api.nvim_strwidth(candidate) <= budget then
      return ellipsis .. candidate
    end
  end
  return ellipsis
end

---@class mbkvim.PickerItem
---@field label string

---@class mbkvim.PickerOpts
---@field title string
---@field items mbkvim.PickerItem[]
---@field on_select fun(item: table, index: integer)
---@field actions? table<string, fun(item: table, index: integer)>
---@field footer? string
---@field max_width? integer
---@field max_height? integer

---@param opts mbkvim.PickerOpts
function M.open(opts)
  local items = opts.items or {}
  if #items == 0 then
    return
  end

  local title = opts.title or "Select"
  local footer = opts.footer or "Enter select  q close"
  local max_width = math.min(opts.max_width or 80, math.max(vim.o.columns - 6, 20))
  local max_height = math.max(vim.o.lines - 6, 1)

  local max_label_width = 0
  for _, item in ipairs(items) do
    max_label_width = math.max(max_label_width, vim.api.nvim_strwidth(item.label or tostring(item)))
  end

  local width = math.max(
    vim.api.nvim_strwidth(title) + 4,
    vim.api.nvim_strwidth(footer) + 4,
    max_label_width + 2,
    24
  )
  width = math.max(20, math.min(width, max_width))
  local height = math.max(1, math.min(#items, opts.max_height or 12, max_height))

  local lines = {}
  for i, item in ipairs(items) do
    lines[i] = " " .. tail_fit(item.label or tostring(item), width - 2)
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].buflisted = false
  vim.bo[buf].filetype = "mbkvim_picker"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false

  local row = math.max(0, math.floor((vim.o.lines - height - 2) / 2))
  local col = math.max(0, math.floor((vim.o.columns - width - 2) / 2))

  local ok, win = pcall(vim.api.nvim_open_win, buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = row,
    col = col,
    style = "minimal",
    border = "rounded",
    title = " " .. title .. " ",
    title_pos = "center",
    footer = " " .. footer .. " ",
    footer_pos = "center",
    zindex = 50,
  })

  if not ok then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    vim.notify("mbkvim picker: " .. tostring(win), vim.log.levels.ERROR, { title = "mbkvim" })
    return
  end

  vim.wo[win].cursorline = true
  vim.wo[win].wrap = false
  vim.wo[win].winhighlight = "CursorLine:Visual"
  vim.api.nvim_win_set_cursor(win, { 1, 0 })

  local closed = false

  local function close()
    if closed then
      return
    end
    closed = true
    if vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_close, win, true)
    end
    if vim.api.nvim_buf_is_valid(buf) then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end

  local function current()
    if not vim.api.nvim_win_is_valid(win) then
      return nil, nil
    end
    local lnum = vim.api.nvim_win_get_cursor(win)[1]
    return items[lnum], lnum
  end

  local map = vim.keymap.set
  local map_opts = { buffer = buf, nowait = true, silent = true }

  map("n", "<CR>", function()
    local item, idx = current()
    close()
    if item and opts.on_select then
      opts.on_select(item, idx)
    end
  end, vim.tbl_extend("force", map_opts, { desc = "Select item" }))

  for _, key in ipairs({ "q", "<Esc>", "<C-c>" }) do
    map("n", key, close, vim.tbl_extend("force", map_opts, { desc = "Close picker" }))
  end

  for key, handler in pairs(opts.actions or {}) do
    map("n", key, function()
      local item, idx = current()
      close()
      if item and handler then
        handler(item, idx)
      end
    end, vim.tbl_extend("force", map_opts, { desc = "Picker action" }))
  end
end

return M
