local M = {}

M.version = "0.2.0"

function M.setup(opts)
  opts = opts or {}
  require("mbkvim.marks").setup(opts.marks)
  require("mbkvim.tasks").setup(opts.tasks)
  require("mbkvim.todo").setup(opts.todo)
  require("mbkvim.grep").setup(opts.grep)
  require("mbkvim.buffers").setup(opts.buffers)
end

return M
