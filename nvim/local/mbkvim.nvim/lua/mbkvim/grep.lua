local project = require("mbkvim.project")
local search = require("mbkvim.search")

local M = {}

local config = {
  markers = nil,
  keymap = "<leader>sg",
}

local function run(query, root)
  search.run({
    root = root,
    regex = query,
    title = "Grep: " .. query,
    source = "mbkvim.grep",
  })
end

function M.search(opts)
  opts = opts or {}
  local root = opts.root or project.root(config.markers)
  local query = opts.query

  if query and query ~= "" then
    run(query, root)
    return
  end

  vim.ui.input({ prompt = "Grep in " .. project.name(root) .. ": " }, function(input)
    if input and input ~= "" then
      run(input, root)
    end
  end)
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})

  if config.keymap then
    vim.keymap.set("n", config.keymap, M.search, { desc = "Search in project" })
  end

  vim.api.nvim_create_user_command("MbkGrep", function(args)
    M.search({ query = args.args ~= "" and args.args or nil })
  end, { nargs = "*", desc = "Search in project (ripgrep/git grep/grep)" })
end

return M
