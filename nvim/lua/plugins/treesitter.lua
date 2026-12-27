return {
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      ts.setup()

      local parsers = {
        "rust",
        "toml",
        "ron",
        "lua",
        "vim",
        "vimdoc",
        "query",
        "markdown",
        "markdown_inline",
        "c",
      }

      if vim.fn.executable("tree-sitter") == 1 then
        pcall(ts.install, parsers)
      end

      local function start(buf)
        if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype ~= "" then
          pcall(vim.treesitter.start, buf)
        end
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("mbk_treesitter", { clear = true }),
        callback = function(args)
          start(args.buf)
        end,
      })

      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) then
          start(buf)
        end
      end
    end,
  },
}
