# MBKCHELvim

A modular Neovim configuration optimized for Rust and general development.

## Requirements

- Neovim 0.11+ (tested on 0.12.7)
- `git` — lazy.nvim bootstrap and `git grep` search fallback
- `ripgrep` (`rg`) — optional, preferred backend for TODO and project grep
- `grep` — final fallback for project search
- Optional: `tree-sitter-cli` — `nvim-treesitter` (main branch) uses it to build parsers for Rust, TOML, RON, Lua, etc.
- Optional: `wl-copy` / `wl-paste` — native Wayland clipboard. Without them Neovim falls back to OSC52 where supported.
- For Rust: `rust-analyzer` must be available as a Rust component (`rustup component add rust-analyzer`).
- For Makefile tasks: GNU Make (`make`) must be in `PATH`.

## Structure

```text
init.lua                  -- entry point
lua/config/
  options.lua             -- editor options
  keymaps.lua             -- general keymaps
  autocmds.lua            -- small quality-of-life autocommands
  lazy.lua                -- lazy.nvim setup
  actions.lua             -- dashboard helpers
lua/plugins/              -- plugin specs
local/mbkvim.nvim/        -- custom local plugin
```

## Custom plugin: `mbkvim.nvim`

A small local plugin (no external dependencies) with six modules:

- **Marks** (`mbkvim.marks`) — pin files in the current project and jump to them from a floating picker. Marks are persisted per project root.
- **Tasks** (`mbkvim.tasks`) — detects project tasks from `Cargo.toml`, `Makefile`, `flake.nix`, `justfile`, `go.mod`, `package.json`, and `.mbktasks.json`, then runs the selected task in a floating toggleterm window. Missing executables are reported before launching; Makefile variable assignments and internal targets are ignored.
- **TODO** (`mbkvim.todo`) — searches `TODO`, `FIXME`, `HACK`, `NOTE`, `XXX` and opens results in the quickfix list. Uses `rg` when available, then falls back to `git grep` or `grep`.
- **Grep** (`mbkvim.grep`) — project-wide regex search with the same `rg` → `git grep` → `grep` fallback.
- **Buffers** (`mbkvim.buffers`) — floating picker for listed buffers with switch, vertical split, and safe delete actions.
- **Palette** (`mbkvim.palette`) — live-filtered command palette for user commands, normal-mode keymaps, and recent files. Open with `<leader>p`, `:MbkPalette`, or pre-filter with `:MbkPalette <query>`; type to filter, `↑/↓` or `Ctrl-n/p` to select, `Enter` to run, `Esc` to close.

Project roots are detected from markers such as `Cargo.toml`, `.git`, `flake.nix`, `package.json`, `Makefile`, `justfile`, `go.mod`, and `pyproject.toml`. When the current buffer is an Oil directory, its directory is used for project detection.

### Custom project tasks

Create `.mbktasks.json` in a project root to add tasks that are shown before auto-detected ones:

```json
{
  "tasks": [
    { "label": "Kernel build", "cmd": "make -j$(nproc)" },
    { "label": "Kernel test", "cmd": "make kselftest" }
  ]
}
```

A simple label-to-command map also works:

```json
{
  "Build": "cargo build --release",
  "Watch tests": "cargo watch -x test"
}
```

Commands run with the project root as the working directory.

### Commands

- `:MbkMarks` — open pinned files
- `:MbkMarkToggle` — pin/unpin the current file
- `:MbkTask` — pick and run a project task
- `:MbkTodo [patterns...]` — search TODO comments (custom patterns can be passed as arguments)
- `:MbkGrep [query]` — search the project; prompts for a query if omitted
- `:MbkBuffers` — browse open buffers
- `:MbkPalette [query]` — open command palette (commands, keymaps, recent files)

## Keymaps

Leader key: `Space`.

### General / editing

| Key | Action |
| --- | --- |
| `Ctrl-s` | Save file |
| `Ctrl-q` | Quit all |
| `Esc` | Clear search highlight |
| `n` / `N` | Next/previous search result, centered |
| `J` / `K` (visual) | Move selection down/up |
| `<` / `>` (visual) | Indent and keep selection |
| `p` (visual) | Paste without overwriting register |
| `Ctrl-h/j/k/l` | Move to window left/down/up/right |
| `Shift-h` / `Shift-l` | Previous/next buffer |
| `<leader>bd` | Delete current buffer (refuses modified buffer) |
| `<leader>bo` | Delete other unmodified buffers |
| `<leader>q` | Toggle quickfix |
| `<leader>d` | Show diagnostic float |
| `[d` / `]d` | Previous/next diagnostic |

### Custom plugin

| Key | Action |
| --- | --- |
| `<leader>mm` | Pin/unpin current file |
| `<leader>ml` | Open pinned files picker (`Enter` open, `s` split, `d` delete) |
| `<leader>rr` | Run project task |
| `<leader>st` | Search TODO/FIXME comments |
| `<leader>sg` | Search project (grep) |
| `<leader>bb` | Browse open buffers (`Enter` open, `s` vsplit, `d` delete) |
| `<leader>p` | Open command palette (`:MbkPalette`) |

### Line length guide

The `colorcolumn` guide is off by default. Toggle or set it on demand:

- `:MbkColorColumn` — toggle the 100-column guide
- `:MbkColorColumn 80` — show a guide at column 80
- `:MbkColorColumn off` — hide the guide

### LSP (buffer-local, after attach)

| Key | Action |
| --- | --- |
| `K` | Hover documentation |
| `gd` / `gD` | Go to definition / declaration |
| `<leader>rn` | Rename symbol |
| `<leader>ca` | Code action |
| `<leader>lf` | Format buffer |

Formatting on save is enabled when an attached LSP client supports formatting. Disable it with `vim.g.mbk_format_on_save = false`.

### Git (gitsigns)

| Key | Action |
| --- | --- |
| `]c` / `[c` | Next/previous hunk |
| `<leader>hs` | Stage hunk (also visual) |
| `<leader>hr` | Reset hunk (also visual) |
| `<leader>hS` / `<leader>hR` | Stage/reset buffer |
| `<leader>hu` | Undo stage hunk |
| `<leader>hp` | Preview hunk |
| `<leader>hb` | Blame line |
| `<leader>hd` | Diff this |
| `<leader>hq` | Hunks to quickfix |
| `<leader>hB` / `<leader>hw` | Toggle line blame / word diff |
| `ih` | Select hunk (operator/visual) |

### Files, terminal, dashboard

| Key | Action |
| --- | --- |
| `-` | Open parent directory in Oil |
| `<leader>e` | Toggle Oil sidebar |
| `Ctrl-t` | Toggle floating terminal (toggleterm) |
| `Ctrl-/`, `Ctrl-_` | Toggle terminal |
| `Esc` (terminal) | Terminal normal mode |
| Dashboard `e` / `f` / `r` / `c` / `l` / `q` | New file / Oil / recent files / config / Lazy / quit |

## Notes

- `nvim-treesitter` on the main branch does not auto-enable highlighting; this config starts it on `FileType` and installs the configured parsers when `tree-sitter` CLI is available.
- `crates.nvim` uses its built-in LSP integration for `Cargo.toml` completion, hover and code actions.
- Searches are asynchronous. The quickfix title shows the result count and the backend used (`ripgrep`, `git grep`, or `grep`).
- If `rust-analyzer` is not available, install it with `rustup component add rust-analyzer` and restart Neovim.
