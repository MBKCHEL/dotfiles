local project = require("mbkvim.project")

local M = {}

local generation = 0

local function notify(message, level, source)
  vim.notify(message, level or vim.log.levels.INFO, { title = source or "mbkvim.search" })
end

local function executable(name)
  return vim.fn.executable(name) == 1
end

local function is_git_worktree(root)
  if not executable("git") then
    return false
  end

  local ok, result = pcall(function()
    return vim.system({ "git", "-C", root, "rev-parse", "--is-inside-work-tree" }, { text = true }):wait()
  end)
  return ok and result.code == 0 and vim.trim(result.stdout or "") == "true"
end

local function parse_vimgrep(line)
  local filename, lnum, col, text = line:match("^(.-):(%d+):(%d+):(.*)$")
  if not filename then
    return nil
  end
  return {
    filename = filename,
    lnum = tonumber(lnum),
    col = tonumber(col),
    text = text,
  }
end

local function parse_grep(line)
  local filename, lnum, text = line:match("^(.-):(%d+):(.*)$")
  if not filename then
    return nil
  end
  return {
    filename = filename,
    lnum = tonumber(lnum),
    col = 1,
    text = text,
  }
end

local function grep_command(root, regex)
  local path = vim.fs.normalize(root)
  if executable("rg") then
    return {
      name = "ripgrep",
      cmd = {
        "rg",
        "--vimgrep",
        "--no-heading",
        "--color=never",
        "--smart-case",
        "--regexp",
        regex,
      },
      parse = parse_vimgrep,
      cwd = path,
    }
  end

  if is_git_worktree(root) then
    return {
      name = "git grep",
      cmd = {
        "git",
        "grep",
        "--no-color",
        "-n",
        "-I",
        "-E",
        "-e",
        regex,
        "--",
        ".",
      },
      parse = parse_grep,
      cwd = path,
    }
  end

  if executable("grep") then
    return {
      name = "grep",
      cmd = {
        "grep",
        "-R",
        "-n",
        "-I",
        "-E",
        "--color=never",
        "--exclude-dir=.git",
        "--exclude-dir=.hg",
        "--exclude-dir=.svn",
        "--exclude-dir=node_modules",
        "--exclude-dir=target",
        "--exclude-dir=build",
        "--exclude-dir=dist",
        "-e",
        regex,
        ".",
      },
      parse = parse_grep,
      cwd = path,
    }
  end
end

local function to_qf_items(lines, root, parse)
  local items = {}
  for line in lines:gmatch("[^\r\n]+") do
    local item = parse(line)
    if item and item.filename then
      local filename = item.filename:gsub("^%./", "")
      if not filename:match("^/") then
        filename = vim.fs.joinpath(root, filename)
      end
      items[#items + 1] = {
        filename = vim.fs.normalize(filename),
        lnum = item.lnum,
        col = item.col or 1,
        text = item.text or "",
      }
    end
  end
  return items
end

---@class mbkvim.SearchOpts
---@field root string
---@field regex string
---@field title string
---@field source? string

---@param opts mbkvim.SearchOpts
function M.run(opts)
  local root = vim.fs.normalize(opts.root)
  local title = opts.title or "Search"
  local source = opts.source or "mbkvim.search"
  local backend = grep_command(root, opts.regex)
  if not backend then
    notify("No search tool found. Install ripgrep, git, or grep.", vim.log.levels.ERROR, source)
    return
  end

  generation = generation + 1
  local current = generation

  vim.system(backend.cmd, { cwd = backend.cwd, text = true }, function(result)
    vim.schedule(function()
      if current ~= generation then
        return
      end

      if result.code == 1 then
        notify("Nothing found in " .. project.name(root), vim.log.levels.INFO, source)
        return
      end

      if result.code ~= 0 then
        local details = vim.trim(result.stderr or "")
        if details == "" then
          details = ("%s exited with code %s"):format(backend.name, tostring(result.code))
        end
        notify(details, vim.log.levels.ERROR, source)
        return
      end

      local items = to_qf_items(result.stdout or "", root, backend.parse)
      if #items == 0 then
        notify("Nothing found in " .. project.name(root), vim.log.levels.INFO, source)
        return
      end

      vim.fn.setqflist({}, " ", {
        title = ("%s (%d, %s)"):format(title, #items, backend.name),
        items = items,
      })
      pcall(vim.cmd, "copen")
    end)
  end)
end

return M
