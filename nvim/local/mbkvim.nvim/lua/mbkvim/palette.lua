local M = {}

local config = {
  keymap = "<leader>p",
  max_results = 10,
  max_files = 25,
  show_keymaps = true,
  show_files = true,
}

local current_state

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "mbkvim.palette" })
end

local function fit_head(text, max_width)
  text = (text or ""):gsub("[\r\n]+", " ")
  if vim.api.nvim_strwidth(text) <= max_width then
    return text
  end

  local ellipsis = "…"
  local budget = max_width - vim.api.nvim_strwidth(ellipsis)
  if budget <= 0 then
    return ellipsis
  end

  for idx = vim.fn.strchars(text) - 1, 0, -1 do
    local candidate = vim.fn.strcharpart(text, 0, idx)
    if vim.api.nvim_strwidth(candidate) <= budget then
      return candidate .. ellipsis
    end
  end
  return ellipsis
end

local function fit_tail(text, max_width)
  text = (text or ""):gsub("[\r\n]+", " ")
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

local function display_lhs(lhs)
  local text = vim.fn.keytrans(lhs)
  if vim.g.mapleader == " " and text:sub(1, 7) == "<Space>" then
    text = "<leader>" .. text:sub(8)
  end
  return text
end

local function collect_commands(items)
  local commands = vim.api.nvim_get_commands({ builtin = false })
  local names = {}
  for name, command in pairs(commands) do
    if name ~= "MbkPalette" and (command.desc ~= "" or name:match("^Mbk")) then
      names[#names + 1] = name
    end
  end

  table.sort(names, function(a, b)
    local a_mbk = a:match("^Mbk") ~= nil
    local b_mbk = b:match("^Mbk") ~= nil
    if a_mbk ~= b_mbk then
      return a_mbk
    end
    return a < b
  end)

  for _, name in ipairs(names) do
    local command = commands[name]
    local desc = command.desc
    if desc == nil or desc == "" then
      desc = "User command"
    end
    items[#items + 1] = {
      kind = "command",
      label = ":" .. name,
      desc = desc,
      cmd = name,
    }
  end
end

local function collect_keymaps(items)
  if not config.show_keymaps then
    return
  end

  local maps = vim.api.nvim_get_keymap("n")
  table.sort(maps, function(a, b)
    return (a.lhsraw or a.lhs) < (b.lhsraw or b.lhs)
  end)

  local seen = {}
  for _, map in ipairs(maps) do
    local lhs = map.lhsraw or map.lhs
    local desc = map.desc or ""
    local sid = map.sid or 0
    local label = display_lhs(lhs)
    if
      desc ~= ""
      and desc ~= "Command palette"
      and sid >= 0
      and not label:match("^<Plug>")
      and not seen[lhs]
    then
      seen[lhs] = true
      items[#items + 1] = {
        kind = "keymap",
        label = label,
        desc = desc,
        keys = lhs,
      }
    end
  end
end

local function collect_files(items)
  if not config.show_files then
    return
  end

  local seen = {}
  local count = 0
  for _, file in ipairs(vim.v.oldfiles) do
    if count >= config.max_files then
      break
    end
    if file ~= "" and not seen[file] and vim.fn.filereadable(file) == 1 then
      seen[file] = true
      count = count + 1
      items[#items + 1] = {
        kind = "file",
        label = vim.fn.fnamemodify(file, ":~"),
        desc = "Recent file",
        path = file,
      }
    end
  end
end

function M.collect()
  local items = {}
  collect_commands(items)
  collect_keymaps(items)
  collect_files(items)
  return items
end

local function token_score(token, haystack)
  local plain = haystack:lower()
  local pos = plain:find(token, 1, true)
  if pos then
    return 200 - math.min(pos, 100) + (#token * 3)
  end

  local ti = 1
  local hi = 1
  local first
  local gaps = 0
  local token_len = #token
  local haystack_len = #plain
  while ti <= token_len and hi <= haystack_len do
    if token:sub(ti, ti) == plain:sub(hi, hi) then
      if not first then
        first = hi
      end
      ti = ti + 1
    elseif first then
      gaps = gaps + 1
    end
    hi = hi + 1
  end

  if ti > token_len then
    return 60 - math.min(first or 0, 25) - math.min(gaps, 25)
  end
end

---@param query string
---@param items? table[]
---@param limit? integer
function M.filter(query, items, limit)
  items = items or M.collect()
  limit = limit or config.max_results or 10
  query = vim.trim((query or ""):lower())

  local tokens = {}
  if query ~= "" then
    tokens = vim.split(query, "%s+", { trimempty = true })
  end

  local results = {}
  for index, item in ipairs(items) do
    local haystack = item.label .. " " .. item.desc .. " " .. item.kind
    local score = 0
    local matched = true

    for _, token in ipairs(tokens) do
      local token_result = token_score(token, haystack)
      if not token_result then
        matched = false
        break
      end
      score = score + token_result
    end

    if matched then
      results[#results + 1] = {
        item = item,
        score = score,
        index = index,
      }
    end
  end

  if #tokens > 0 then
    table.sort(results, function(a, b)
      if a.score ~= b.score then
        return a.score > b.score
      end
      return a.index < b.index
    end)
  end

  local filtered = {}
  for i = 1, math.min(#results, limit) do
    filtered[i] = results[i].item
  end
  return filtered, #results
end

local function display_item(item, width)
  local tag = item.kind == "command" and "cmd" or item.kind == "keymap" and "key" or "file"
  local prefix = "  [" .. tag .. "] "
  local desc = item.desc ~= "" and ("  —  " .. item.desc) or ""
  local body_width = math.max(1, width - vim.api.nvim_strwidth(prefix))
  local label

  if item.kind == "file" then
    label = fit_tail(item.label .. desc, body_width)
  else
    label = fit_head(item.label .. desc, body_width)
  end
  return prefix .. label
end

local function close(state)
  if state.closed then
    return
  end
  state.closed = true

  if state.augroup then
    pcall(vim.api.nvim_del_augroup_by_id, state.augroup)
  end
  if vim.fn.mode():match("[iR]") then
    pcall(vim.cmd, "stopinsert")
  end
  if state.win and vim.api.nvim_win_is_valid(state.win) then
    pcall(vim.api.nvim_win_close, state.win, true)
  end
  if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
    pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
  end
  if current_state == state then
    current_state = nil
  end
end

local function render(state, update_prompt)
  if not vim.api.nvim_buf_is_valid(state.buf) then
    return
  end

  state.updating = true

  if update_prompt then
    vim.api.nvim_buf_set_lines(state.buf, 0, 1, false, { "> " .. state.query })
    pcall(vim.api.nvim_win_set_cursor, state.win, { 1, 2 + #state.query })
  end

  state.filtered, state.total_matches = M.filter(state.query, state.items, state.max_visible)
  if state.selected > #state.filtered then
    state.selected = #state.filtered
  end
  if state.selected < 1 then
    state.selected = 1
  end

  local separator = ("─ %d/%d "):format(#state.filtered, state.total_matches or #state.filtered)
  local separator_width = vim.api.nvim_strwidth(separator)
  if state.width > separator_width then
    separator = separator .. string.rep("─", state.width - separator_width)
  end
  separator = fit_head(separator, state.width)

  local lines = { separator }
  for i = 1, state.max_visible do
    local item = state.filtered[i]
    if item then
      lines[#lines + 1] = display_item(item, state.width)
    else
      lines[#lines + 1] = ""
    end
  end
  vim.api.nvim_buf_set_lines(state.buf, 1, -1, false, lines)

  vim.api.nvim_buf_clear_namespace(state.buf, state.ns, 0, -1)
  if #state.filtered > 0 and state.selected >= 1 then
    vim.api.nvim_buf_add_highlight(
      state.buf,
      state.ns,
      "MbkPaletteSelection",
      state.selected + 1,
      0,
      -1
    )
  end

  state.updating = false
end

local function refresh_from_buffer(state)
  if state.updating or state.closed or not vim.api.nvim_buf_is_valid(state.buf) then
    return
  end
  local line = vim.api.nvim_buf_get_lines(state.buf, 0, 1, false)[1] or ""
  local query = line:sub(3)
  if query == state.query then
    return
  end
  state.query = query
  state.selected = 1
  render(state, false)
end

local function move(state, delta)
  local count = #state.filtered
  if count == 0 then
    return
  end
  state.selected = ((state.selected - 1 + delta) % count) + 1
  render(state, false)
end

local function set_query(state, query, cursor_col)
  state.query = query
  if not vim.api.nvim_buf_is_valid(state.buf) then
    return
  end
  vim.api.nvim_buf_set_lines(state.buf, 0, 1, false, { "> " .. query })
  if vim.api.nvim_win_is_valid(state.win) then
    pcall(vim.api.nvim_win_set_cursor, state.win, { 1, cursor_col or (2 + #query) })
  end
  state.selected = 1
  render(state, false)
end

local function delete_before_cursor(state)
  if not vim.api.nvim_win_is_valid(state.win) then
    return
  end
  local cursor = vim.api.nvim_win_get_cursor(state.win)
  local row, col = cursor[1], cursor[2]
  if row ~= 1 or col <= 2 then
    return
  end

  local line = vim.api.nvim_buf_get_lines(state.buf, 0, 1, false)[1] or ""
  local start = col
  while start > 3 and line:byte(start) >= 128 and line:byte(start) < 192 do
    start = start - 1
  end
  local new_line = line:sub(1, start - 1) .. line:sub(col + 1)
  set_query(state, new_line:sub(3), start - 1)
end

local function delete_word_before_cursor(state)
  if not vim.api.nvim_win_is_valid(state.win) then
    return
  end
  local cursor = vim.api.nvim_win_get_cursor(state.win)
  local row, col = cursor[1], cursor[2]
  if row ~= 1 or col <= 2 then
    return
  end

  local line = vim.api.nvim_buf_get_lines(state.buf, 0, 1, false)[1] or ""
  local start = col
  while start > 2 and line:sub(start, start):match("%s") do
    start = start - 1
  end
  while start > 2 and not line:sub(start, start):match("%s") do
    start = start - 1
  end
  start = start + 1
  local new_line = line:sub(1, start - 1) .. line:sub(col + 1)
  set_query(state, new_line:sub(3), start - 1)
end

local function run_item(item)
  if not item then
    return
  end
  if item.kind == "command" then
    local ok, err = pcall(vim.cmd, item.cmd)
    if not ok then
      notify("Command failed: " .. tostring(err), vim.log.levels.ERROR)
    end
  elseif item.kind == "keymap" then
    vim.api.nvim_feedkeys(item.keys, "mx", false)
  elseif item.kind == "file" then
    local ok, err = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(item.path))
    if not ok then
      notify("Could not open file: " .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

local function confirm(state)
  if state.closed then
    return
  end
  local item = state.filtered[state.selected]
  close(state)
  if item then
    vim.schedule(function()
      run_item(item)
    end)
  end
end

---@param opts? { initial_query?: string }
function M.open(opts)
  opts = opts or {}
  if current_state then
    close(current_state)
  end

  local items = M.collect()
  if #items == 0 then
    notify("No commands, keymaps, or recent files available", vim.log.levels.WARN)
    return
  end

  local width = math.max(30, math.min(vim.o.columns - 6, 88))
  local max_visible = math.max(1, math.min(config.max_results or 10, vim.o.lines - 6))
  local height = max_visible + 2

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].buflisted = false
  vim.bo[buf].filetype = "mbkvim_palette"
  vim.bo[buf].swapfile = false
  vim.bo[buf].undolevels = -1
  vim.bo[buf].modifiable = true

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
    title = " MbkPalette ",
    title_pos = "center",
    footer = " Enter run  ↑/↓ or C-n/C-p select  Esc close ",
    footer_pos = "center",
    zindex = 60,
  })
  if not ok then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    notify("Could not open palette: " .. tostring(win), vim.log.levels.ERROR)
    return
  end

  vim.api.nvim_set_hl(0, "MbkPaletteSelection", { default = true, link = "Visual" })
  vim.wo[win].cursorline = false
  vim.wo[win].wrap = false
  vim.wo[win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder"

  local state = {
    win = win,
    buf = buf,
    items = items,
    filtered = {},
    query = opts.initial_query or "",
    selected = 1,
    total_matches = #items,
    width = width,
    max_visible = max_visible,
    ns = vim.api.nvim_create_namespace("mbkvim_palette"),
    updating = false,
    closed = false,
  }
  current_state = state

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "> " .. state.query })
  render(state, false)

  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, {
      buffer = buf,
      nowait = true,
      silent = true,
      desc = desc,
    })
  end

  local function wrap(handler)
    return function()
      if not state.closed then
        handler()
      end
    end
  end

  map({ "i", "n" }, "<CR>", wrap(function()
    confirm(state)
  end), "Run selected item")
  map({ "i", "n" }, "<Esc>", wrap(function()
    close(state)
  end), "Close palette")
  map({ "i", "n" }, "<C-c>", wrap(function()
    close(state)
  end), "Close palette")
  map("n", "q", wrap(function()
    close(state)
  end), "Close palette")
  map("i", "<C-n>", wrap(function()
    move(state, 1)
  end), "Next item")
  map("i", "<C-p>", wrap(function()
    move(state, -1)
  end), "Previous item")
  map("i", "<Down>", wrap(function()
    move(state, 1)
  end), "Next item")
  map("i", "<Up>", wrap(function()
    move(state, -1)
  end), "Previous item")
  map("i", "<Tab>", wrap(function()
    move(state, 1)
  end), "Next item")
  map("i", "<S-Tab>", wrap(function()
    move(state, -1)
  end), "Previous item")
  map("i", "<C-j>", wrap(function()
    move(state, 1)
  end), "Next item")
  map("i", "<C-k>", wrap(function()
    move(state, -1)
  end), "Previous item")
  map({ "i", "n" }, "<C-n>", wrap(function()
    move(state, 1)
  end), "Next item")
  map({ "i", "n" }, "<C-p>", wrap(function()
    move(state, -1)
  end), "Previous item")
  map({ "i", "n" }, "<Down>", wrap(function()
    move(state, 1)
  end), "Next item")
  map({ "i", "n" }, "<Up>", wrap(function()
    move(state, -1)
  end), "Previous item")
  map("i", "<BS>", wrap(function()
    delete_before_cursor(state)
  end), "Delete character")
  map("i", "<C-h>", wrap(function()
    delete_before_cursor(state)
  end), "Delete character")
  map("i", "<C-w>", wrap(function()
    delete_word_before_cursor(state)
  end), "Delete word")
  map("i", "<C-u>", wrap(function()
    set_query(state, "", 2)
  end), "Clear query")

  state.augroup = vim.api.nvim_create_augroup("mbkvim_palette_" .. buf, { clear = true })
  vim.api.nvim_create_autocmd("TextChangedI", {
    group = state.augroup,
    buffer = buf,
    callback = function()
      refresh_from_buffer(state)
    end,
  })

  pcall(vim.api.nvim_win_set_cursor, win, { 1, 2 + #state.query })
  vim.cmd("startinsert!")
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})

  if config.keymap then
    vim.keymap.set("n", config.keymap, function()
      M.open()
    end, { desc = "Command palette" })
  end

  vim.api.nvim_create_user_command("MbkPalette", function(args)
    M.open({ initial_query = args.args ~= "" and args.args or nil })
  end, { nargs = "*", desc = "Open command palette (commands, keymaps, recent files)" })
end

return M
