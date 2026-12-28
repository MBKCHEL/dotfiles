return {
  {
    dir = vim.fn.stdpath("config") .. "/local/mbkvim.nvim",
    name = "mbkvim.nvim",
    lazy = false,
    config = function()
      require("mbkvim").setup({
        marks = {
          keymaps = {
            toggle = "<leader>mm",
            list = "<leader>ml",
          },
        },
        tasks = {
          keymap = "<leader>rr",
        },
        todo = {
          keymap = "<leader>st",
        },
        grep = {
          keymap = "<leader>sg",
        },
        buffers = {
          keymap = "<leader>bb",
        },
        palette = {
          keymap = "<leader>p",
        },
      })
    end,
  },
}
