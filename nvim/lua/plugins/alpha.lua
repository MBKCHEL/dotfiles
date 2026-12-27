return {
  {
    "goolord/alpha-nvim",
    event = "VimEnter",
    config = function()
      local alpha = require("alpha")
      local dashboard = require("alpha.themes.dashboard")

      dashboard.section.header.val = {
        "M B K C H E L",
      }
      dashboard.section.header.opts.hl = "Title"

      dashboard.section.buttons.val = {
        dashboard.button("e", "New File", "<cmd>lua require('config.actions').new_file()<CR>"),
        dashboard.button("f", "Files (oil)", "<cmd>Oil<CR>"),
        dashboard.button("r", "Recent Files", "<cmd>lua require('config.actions').recent_files()<CR>"),
        dashboard.button("c", "Config nvim", "<cmd>e ~/.config/nvim/init.lua<CR>"),
        dashboard.button("l", "Plugins (Lazy)", "<cmd>Lazy<CR>"),
        dashboard.button("q", "Quit", "<cmd>qa<CR>"),
      }

      alpha.setup(dashboard.config)
    end,
  },
}
