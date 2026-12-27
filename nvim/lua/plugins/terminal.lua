return {
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    opts = {
      size = 18,
      open_mapping = [[<C-t>]],
      hide_numbers = true,
      shade_terminals = true,
      start_in_insert = true,
      direction = "float",
      close_on_exit = false,
      float_opts = {
        border = "curved",
      },
    },
    config = function(_, opts)
      require("toggleterm").setup(opts)

      local map = vim.keymap.set
      map({ "n", "t" }, "<C-/>", "<cmd>ToggleTerm<CR>", { desc = "Toggle terminal" })
      map({ "n", "t" }, "<C-_>", "<cmd>ToggleTerm<CR>", { desc = "Toggle terminal" })

      local group = vim.api.nvim_create_augroup("mbk_terminal", { clear = true })
      vim.api.nvim_create_autocmd("TermOpen", {
        group = group,
        pattern = "term://*",
        callback = function()
          vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]], { buffer = 0, desc = "Terminal normal mode" })
        end,
      })
    end,
  },
}
