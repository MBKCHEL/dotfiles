local map = vim.keymap.set

-- General -----------------------------------------------------------------
map({ "n", "i", "v" }, "<C-s>", "<cmd>w<cr>", { desc = "Save file" })
map("n", "<C-q>", "<cmd>qa<cr>", { desc = "Quit all" })
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
map("x", "p", '"_dP', { desc = "Paste without overwriting register" })

-- Editing -----------------------------------------------------------------
map("v", "<", "<gv", { desc = "Indent left" })
map("v", ">", ">gv", { desc = "Indent right" })
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })
map("n", "n", "nzzzv", { desc = "Next search result" })
map("n", "N", "Nzzzv", { desc = "Previous search result" })

-- Windows -----------------------------------------------------------------
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })

-- Buffers -----------------------------------------------------------------
map("n", "<S-h>", "<cmd>bprevious<CR>", { desc = "Previous buffer" })
map("n", "<S-l>", "<cmd>bnext<CR>", { desc = "Next buffer" })

map("n", "<leader>bd", function()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].modified then
    vim.notify("Save or discard changes before closing the buffer", vim.log.levels.WARN)
    return
  end

  local target
  for _, info in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
    if info.bufnr ~= buf then
      target = info.bufnr
      break
    end
  end

  if target then
    vim.cmd("buffer " .. target)
  else
    vim.cmd("enew")
  end
  pcall(vim.cmd, "bdelete " .. buf)
end, { desc = "Delete buffer" })

map("n", "<leader>bo", function()
  local buf = vim.api.nvim_get_current_buf()
  local skipped = 0
  for _, info in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
    if info.bufnr ~= buf then
      if vim.bo[info.bufnr].modified then
        skipped = skipped + 1
      else
        pcall(vim.cmd, "bdelete " .. info.bufnr)
      end
    end
  end
  if skipped > 0 then
    vim.notify(("Kept %d modified buffer(s)"):format(skipped), vim.log.levels.INFO)
  end
end, { desc = "Delete other buffers" })

-- Diagnostics / quickfix --------------------------------------------------
map("n", "[d", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Previous diagnostic" })

map("n", "]d", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next diagnostic" })

map("n", "<leader>d", vim.diagnostic.open_float, { desc = "Show diagnostic" })

map("n", "<leader>q", function()
  local quickfix_open = false
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local info = vim.fn.getwininfo(win)[1]
    if info and info.quickfix == 1 then
      quickfix_open = true
      break
    end
  end
  vim.cmd(quickfix_open and "cclose" or "copen")
end, { desc = "Toggle quickfix" })
