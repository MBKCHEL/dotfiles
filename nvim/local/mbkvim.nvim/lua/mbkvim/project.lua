local M = {}

M.default_markers = {
  "Cargo.toml",
  ".git",
  "flake.nix",
  "package.json",
  "Makefile",
  "justfile",
  "go.mod",
  "pyproject.toml",
}

local function oil_dir(buf, name)
  if vim.bo[buf].filetype == "oil" or name:match("^oil://") then
    local ok, oil = pcall(require, "oil")
    if ok and type(oil.get_current_dir) == "function" then
      local dir = oil.get_current_dir(buf)
      if dir and dir ~= "" then
        return dir
      end
    end

    local raw = name:match("^oil://(.+)$")
    if raw then
      raw = vim.uri_decode(raw):gsub("[/\\]+$", "")
      if raw ~= "" then
        return raw
      end
    end
  end
end

function M.root(markers)
  markers = markers or M.default_markers
  local buf = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)
  local start

  if name ~= "" then
    start = oil_dir(buf, name)
  end
  if not start and name ~= "" and vim.bo[buf].buftype == "" then
    start = vim.fs.dirname(name)
  end
  if not start or start == "" then
    start = vim.fn.getcwd()
  end

  local root = vim.fs.root(start, markers)
  return vim.fs.normalize(root or vim.fn.getcwd())
end

function M.name(root)
  local name = vim.fn.fnamemodify(root, ":t")
  return name ~= "" and name or root
end

function M.relative(path, root)
  local rel = vim.fs.relpath(root, path)
  if rel and rel ~= "" then
    return rel
  end
  return vim.fn.fnamemodify(path, ":~")
end

return M
