local opt = vim.opt

-- Clipboard ---------------------------------------------------------------
opt.clipboard = "unnamedplus"

if vim.fn.has("wsl") == 0 and vim.fn.executable("wl-copy") == 1 then
  vim.g.clipboard = {
    name = "wl-clipboard",
    copy = {
      ["+"] = "wl-copy",
      ["*"] = "wl-copy",
    },
    paste = {
      ["+"] = "wl-paste --no-newline",
      ["*"] = "wl-paste --no-newline",
    },
    cache_enabled = 1,
  }
end

-- UI ----------------------------------------------------------------------
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.termguicolors = true
opt.winborder = "rounded"
opt.laststatus = 3
opt.showmode = true
opt.pumheight = 12
opt.wrap = false
opt.list = true
opt.listchars = { tab = "»·", trail = "·", nbsp = "␣" }
opt.fillchars = { eob = " " }
opt.scrolloff = 8
opt.sidescrolloff = 8

vim.api.nvim_create_user_command("MbkColorColumn", function(args)
  local width = args.args ~= "" and args.args or (vim.wo.colorcolumn == "" and "100" or "")
  if width == "off" then
    width = ""
  end
  vim.wo.colorcolumn = width
end, {
  nargs = "?",
  desc = "Toggle colorcolumn (default 100) or set width, e.g. :MbkColorColumn 80 / :MbkColorColumn off",
})

-- Editing -----------------------------------------------------------------
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smartindent = true
opt.hidden = true
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"
opt.splitright = true
opt.splitbelow = true
opt.mouse = "a"
opt.confirm = true
opt.completeopt = { "menu", "menuone", "noselect" }
opt.wildmode = "longest:full,full"
opt.wildoptions = "pum,tagfile"

-- Persistence -------------------------------------------------------------
opt.undofile = true
opt.undolevels = 10000
local undodir = vim.fs.joinpath(vim.fn.stdpath("state"), "undo")
vim.fn.mkdir(undodir, "p")
opt.undodir = undodir
opt.swapfile = false
opt.backup = false

-- Performance / responsiveness --------------------------------------------
opt.updatetime = 200
opt.timeoutlen = 300
