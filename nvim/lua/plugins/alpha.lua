return {
    {
        "goolord/alpha-nvim",
        event = "VimEnter",
        config = function()
            local alpha = require("alpha")
            local dashboard = require("alpha.themes.dashboard")

            _G.new_file_in_home = function()
                local home = vim.fn.expand("~")
                local path = home .. "/new.txt"
                local n = 1
                while vim.uv.fs_stat(path) do
                    n = n + 1
                    path = home .. "/new" .. n .. ".txt"
                end
                vim.cmd("edit " .. vim.fn.fnameescape(path))
                vim.cmd("startinsert")
            end

            dashboard.section.header.val = {
                "M B K C H E L",
            }

            dashboard.section.buttons.val = {
                dashboard.button("e", "New File", "<cmd>lua new_file_in_home()<CR>"),
                dashboard.button("f", "Files (oil)", "<cmd>Oil<CR>"),
                dashboard.button("r", "Recent Files", "<cmd>browse oldfiles<CR>"),
                dashboard.button("c", "Config nvim", "<cmd>e ~/.config/nvim/init.lua<CR>"),
                dashboard.button("l", "Plugins (Lazy)", "<cmd>Lazy<CR>"),
                dashboard.button("q", "Quit", "<cmd>qa<CR>"),
            }

            alpha.setup(dashboard.config)
        end,
    },
}
