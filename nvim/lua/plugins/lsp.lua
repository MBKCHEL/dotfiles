return {
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
    },
    config = function()
      local group = vim.api.nvim_create_augroup("mbk_lsp", { clear = true })
      local capabilities = require("cmp_nvim_lsp").default_capabilities()

      vim.diagnostic.config({
        virtual_text = { spacing = 4, prefix = "●" },
        signs = true,
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          focusable = false,
          style = "minimal",
          border = "rounded",
          source = "if_many",
        },
      })

      vim.lsp.config("*", {
        capabilities = capabilities,
      })

      vim.lsp.config("rust_analyzer", {
        settings = {
          ["rust-analyzer"] = {
            check = {
              command = "clippy",
            },
          },
        },
      })

      if vim.fn.executable("rust-analyzer") == 1 then
        vim.lsp.enable("rust_analyzer")
      else
        vim.schedule(function()
          vim.notify(
            "rust-analyzer not found. Run `rustup component add rust-analyzer` or add it to PATH.",
            vim.log.levels.WARN,
            { title = "mbkvim.lsp" }
          )
        end)
      end

      vim.api.nvim_create_autocmd("LspAttach", {
        group = group,
        callback = function(args)
          local buf = args.buf
          local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
          end

          map("n", "K", vim.lsp.buf.hover, "Hover documentation")
          map("n", "gd", vim.lsp.buf.definition, "Go to definition")
          map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
          map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
          map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
          map("n", "<leader>lf", function()
            vim.lsp.buf.format({ bufnr = buf, async = true })
          end, "Format buffer")
        end,
      })

      vim.api.nvim_create_autocmd("BufWritePre", {
        group = group,
        callback = function(args)
          if vim.g.mbk_format_on_save == false then
            return
          end
          for _, client in ipairs(vim.lsp.get_clients({ bufnr = args.buf })) do
            if client:supports_method("textDocument/formatting", args.buf) then
              vim.lsp.buf.format({
                bufnr = args.buf,
                id = client.id,
                timeout_ms = 2000,
              })
              break
            end
          end
        end,
      })
    end,
  },
}
