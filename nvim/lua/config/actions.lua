local M = {}

function M.new_file()
  local home = vim.fn.expand("~")
  local path = vim.fs.joinpath(home, "new.txt")
  local n = 1
  while vim.uv.fs_stat(path) do
    n = n + 1
    path = vim.fs.joinpath(home, "new" .. n .. ".txt")
  end
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  vim.cmd.startinsert()
end

function M.recent_files()
  local files = {}
  local seen = {}
  for _, file in ipairs(vim.v.oldfiles) do
    if not seen[file] and vim.fn.filereadable(file) == 1 then
      seen[file] = true
      table.insert(files, file)
      if #files >= 30 then
        break
      end
    end
  end

  if #files == 0 then
    vim.notify("No recent files", vim.log.levels.INFO)
    return
  end

  vim.ui.select(files, {
    prompt = "Recent files",
    format_item = function(item)
      return vim.fn.fnamemodify(item, ":~:.")
    end,
  }, function(choice)
    if choice then
      vim.cmd("edit " .. vim.fn.fnameescape(choice))
    end
  end)
end

return M
