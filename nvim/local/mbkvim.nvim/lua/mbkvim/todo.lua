local project = require("mbkvim.project")
local search = require("mbkvim.search")

local M = {}

local config = {
  markers = nil,
  keymap = "<leader>st",
  patterns = { "TODO", "FIXME", "HACK", "NOTE", "XXX" },
}

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "mbkvim.todo" })
end

function M.search(opts)
  opts = opts or {}
  local root = opts.root or project.root(config.markers)
  local patterns = opts.patterns or config.patterns

  if not patterns or #patterns == 0 then
    notify("No TODO patterns configured", vim.log.levels.WARN)
    return
  end

  local regex = "\\b(" .. table.concat(patterns, "|") .. ")\\b"
  search.run({
    root = root,
    regex = regex,
    title = "TODO",
    source = "mbkvim.todo",
  })
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})

  if config.keymap then
    vim.keymap.set("n", config.keymap, M.search, { desc = "Search TODO/FIXME comments" })
  end

  vim.api.nvim_create_user_command("MbkTodo", function(args)
    local patterns = nil
    if args.args ~= "" then
      patterns = vim.split(args.args, "%s+", { trimempty = true })
    end
    M.search({ patterns = patterns })
  end, { nargs = "?", desc = "Search TODO/FIXME comments" })
end

return M
