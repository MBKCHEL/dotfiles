# mbkvim.nvim

A tiny local plugin used by MBKCHELvim. Pure Lua, no external dependencies.

## Modules

### `mbkvim.marks`

Project-scoped pinned files stored in `stdpath("state") .. "/mbkvim-marks.json"`.

- `require("mbkvim.marks").toggle()` — pin/unpin current file
- `require("mbkvim.marks").list()` — open floating picker

Default keymaps: `<leader>mm` toggle, `<leader>ml` list. Commands: `:MbkMarks`, `:MbkMarkToggle`.

Picker keys: `Enter` open, `s` vertical split, `d` unpin, `q`/`Esc` close.

### `mbkvim.tasks`

Detects tasks from:

- `Cargo.toml` — check, build, test, clippy, run, fmt
- `Makefile` — default target and parsed targets (variable assignments and internal `.`/`_`/ALL_CAPS targets are skipped)
- `flake.nix` — flake check, build, develop
- `justfile` — default `just` and parsed recipes
- `go.mod` — build, test, vet, run
- `package.json` — scripts via `npm run <script>`
- `.mbktasks.json` — custom project tasks, shown first

`.mbktasks.json` can be either an array of `{ "label": "...", "cmd": "..." }` objects (or plain command strings), or a map of label to command:

```json
{
  "tasks": [
    { "label": "Kernel build", "cmd": "make -j$(nproc)" }
  ]
}
```

```json
{
  "Build": "cargo build --release",
  "Watch tests": "cargo watch -x test"
}
```

`require("mbkvim.tasks").run()` opens the picker; the chosen command runs in a floating toggleterm window (falls back to a terminal split). Missing commands are reported before opening the terminal. Default keymap `<leader>rr`, command `:MbkTask`.

### `mbkvim.todo`

Searches `TODO`, `FIXME`, `HACK`, `NOTE`, `XXX` (configurable) and fills the quickfix list. Uses `rg` when available, then `git grep`, then `grep`; search runs asynchronously.

`require("mbkvim.todo").search({ patterns = { ... } })`; default keymap `<leader>st`, command `:MbkTodo [patterns...]`.

### `mbkvim.grep`

Project-wide regex search using the same backends as TODO.

- `require("mbkvim.grep").search({ query = "pattern" })`
- `:MbkGrep [query]` — prompts for a query if omitted
- Default keymap `<leader>sg`

### `mbkvim.buffers`

Floating picker for listed buffers.

- `require("mbkvim.buffers").list()`
- `:MbkBuffers`
- Default keymap `<leader>bb`
- Picker keys: `Enter` open, `s` vertical split, `d` delete unmodified buffer, `q`/`Esc` close

### `mbkvim.palette`

Live-filtered command palette for user commands, normal-mode keymaps, and recent files.

- `require("mbkvim.palette").open({ initial_query = "..." })`
- `:MbkPalette [query]` — pre-filter the palette with an optional query
- Default keymap `<leader>p`
- Type to filter (space-separated tokens, fuzzy matching); `↑`/`↓`, `Ctrl-n`/`Ctrl-p`, or `Tab`/`Shift-Tab` select; `Enter` runs; `Esc` or `Ctrl-c` closes
- Shows `:Mbk*` commands first, then other described user commands, configured keymaps, and recent files

### Shared modules

- `mbkvim.project` — root detection using markers (`Cargo.toml`, `.git`, `flake.nix`, `package.json`, `Makefile`, `justfile`, `go.mod`, `pyproject.toml`) and Oil directory buffers.
- `mbkvim.picker` — dependency-free centered floating list picker.
- `mbkvim.search` — async search backend selection (`rg` → `git grep` → `grep`), quickfix output and stale-result cancellation.

## Setup

```lua
require("mbkvim").setup({
  marks = {
    keymaps = { toggle = "<leader>mm", list = "<leader>ml" },
  },
  tasks = {
    keymap = "<leader>rr",
    use_toggleterm = true,
    custom_file = ".mbktasks.json",
  },
  todo = {
    keymap = "<leader>st",
    patterns = { "TODO", "FIXME", "HACK", "NOTE", "XXX" },
  },
  grep = {
    keymap = "<leader>sg",
  },
  buffers = {
    keymap = "<leader>bb",
  },
  palette = {
    keymap = "<leader>p",
    max_results = 10,
    max_files = 25,
    show_keymaps = true,
    show_files = true,
  },
})
```

See `:help`-free docs in this README; all commands and keymaps are registered globally by `setup()`.
