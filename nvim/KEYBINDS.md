# Neovim keybinds

Leader is `<Space>`. Local leader is `\` (the default, used by the LaTeX keys).
Modes: **n** normal, **v** visual, **i** insert, **t** terminal.

## General

| Key | Mode | Action |
|---|---|---|
| `<leader><leader>` | n | Save |
| `<C-s>` | n | Save |
| `zz` | n | Save and quit (`ZZ`) |
| `<leader>nh` | n | Clear search highlight |
| `<leader>u` | n | Undo |
| `U` | n | Redo |
| `<C-c>` | n | Copy whole file to system clipboard |
| `<leader>s` | n | Substitute word under cursor (whole file) |
| `J` / `K` | v | Move selected lines down / up |
| `<leader>pd` | n | Open PDF path under cursor in zathura |

## Surround (nvim-surround)

| Key | Mode | Action |
|---|---|---|
| `ds(` | n | Delete surrounding `()`, keep content (works with `[ { " ' t` …) |
| `cs([` | n | Change surrounding `()` to `[]` |
| `ys{motion}(` | n | Wrap motion in `()`, e.g. `ysiw(`, `ys$"` |
| `S(` | v | Wrap selection in `()` |

Opening bracket (`(`) adds inner spaces `( x )`, closing (`)`) doesn't `(x)`.

## Buffers & windows

| Key | Mode | Action |
|---|---|---|
| `<Tab>` | n | Next buffer |
| `<C-Tab>` | n | Previous buffer |
| `<C-h/j/k/l>` | n | Move between splits and tmux panes (vim-tmux-navigator) |
| `<C-\>` | n | Jump to previous split/pane (vim-tmux-navigator) |
| `<leader>E` | n | Reload buffer from disk (auto-reloads on focus too; old version gets staged in git so external edits show as hunks) |

## Terminal mode

| Key | Mode | Action |
|---|---|---|
| `<C-n>` | t | Leave terminal mode (normal mode) |
| `<S-Tab>` | t | Previous buffer |
| `<C-q>` | t | Close terminal buffer |
| `<C-h/j/k/l>` | t | Move to split left / down / up / right |

## Telescope

| Key | Mode | Action |
|---|---|---|
| `<leader>ff` | n | Find files |
| `<leader>fg` | n | Live grep |
| `<leader>fb` | n | Buffers |

## LSP (only when a language server is attached)

| Key | Mode | Action |
|---|---|---|
| `gd` | n | Go to definition |
| `gD` | n | Go to declaration |
| `gi` | n | Go to implementation |
| `grr` | n | List references (Neovim built-in) |
| `<leader>D` | n | Go to type definition |
| `K` | n | Hover docs |
| `<C-k>` | n, i | Signature help |
| `<leader>rn` | n | Rename symbol |
| `<leader>ri` | n | Inline variable: replace uses with `(expr)`, delete assignment |
| `<leader>ca` | n, v | Code action |
| `<leader>fm` | n | Format buffer |
| `<leader>wa` | n | Add workspace folder |
| `<leader>wr` | n | Remove workspace folder |
| `<leader>wl` | n | List workspace folders |

## Diagnostics

| Key | Mode | Action |
|---|---|---|
| `<leader>e` | n | Show diagnostics for current line |
| `<leader>q` | n | Send diagnostics to location list |
| `gn` / `gN` | n | Jump to next / previous diagnostic and show it in a popup (also built-in `]d` / `[d`) |

## Completion (blink.cmp, insert mode)

| Key | Action |
|---|---|
| `<CR>` | Accept completion |
| `<C-y>` | Select and accept |
| `<C-space>` | Open menu / toggle docs |
| `<C-e>` | Close menu |
| `<C-n>` / `<C-p>` or `<Down>` / `<Up>` | Next / previous item |
| `<C-f>` / `<C-b>` | Scroll docs down / up |
| `<Tab>` / `<S-Tab>` | Jump to next / previous snippet field |

## Git changes (gitsigns)

| Key | Mode | Action |
|---|---|---|
| `]c` / `[c` | n | Jump to next / previous changed hunk (native diff jump in diff mode) |
| `<leader>gn` / `<leader>gN` | n | Jump to next / previous changed hunk |
| `<leader>gp` | n | Preview the change under cursor (shows old lines) |
| `<leader>gr` | n | Revert the change under cursor |

## Tmux runner / REPL

| Key | Mode | Action |
|---|---|---|
| `<leader>x` | n | Run current file in tmux (typst: toggle `typst watch` + zathura with autosave; tex: toggle continuous `latexmk` + zathura (recompiles on save), see LaTeX; sv/v: run testbench in iverilog; vhd: run testbench in GHDL; RTL schematic: `:HDLpreview`) |
| `<leader>m` | n | Run `make` in the tmux pane (dir: nearest Makefile above the file, else cwd) |
| `<leader>M` | n | Run `make <target>` in the tmux pane (prompts, remembers the last target) |
| `<leader>z` | n | Type any shell command and run it in the tmux pane, in nvim's cwd (`<Tab>` completes, `<Up>` history) |
| `<leader>y` | n | Repeat last tmux command (`<leader>x`, `m`, `M` or `z`) |
| `<leader>rr` | n | Send current cell to tmux REPL |

## Claude Code (claudecode.nvim)

| Key | Mode | Action |
|---|---|---|
| `<leader>ac` | n | Open / close Claude |
| `<leader>af` | n | Focus Claude window |
| `<leader>ar` | n | Resume a session (picker) |
| `<leader>aC` | n | Continue last session |
| `<leader>am` | n | Select model |
| `<leader>ab` | n | Add current file to context |
| `<leader>as` | v | Send selection |
| `<leader>aa` | n | Accept diff |
| `<leader>ad` | n | Reject diff |

## LaTeX

No vimtex: `lua/latex_watch.lua` (latexmk + zathura), `lua/latex_edit.lua` (treesitter edits),
texlab LSP for completion, errors and symbols. Engine per file: `% !TeX program = xelatex`
(default lualatex); sub-files: `% !TeX root = main.tex`. Ctrl-click in zathura jumps to the source.

| Key | Mode | Action |
|---|---|---|
| `<leader>x` / `\ll` | n | Start/stop continuous compile (recompiles on save, zathura opens after the first build) |
| `\lv` | n | Forward search: show cursor position in zathura |
| `\lc` | n | Clean aux files (`latexmk -c`) |
| `\le` | n | Errors/warnings in the location list |
| `\lt` | n | Table of contents (document symbols) |
| `\b` / `\i` / `\e` | n, v | Toggle `\textbf` / `\textit` / `\emph` on word or selection (`\mathbf`, `\mathit`, `\mathrm` in math) |
| `dse` / `cse` | n | Delete / change surrounding environment (`cse` also turns `\[ \]` into an environment) |
| `tse` | n | Toggle star: `equation` <-> `equation*` |
| `ts$` | n | Cycle math: `$..$` -> `\[..\]` -> `equation` -> `$..$` |
| `ds$` | n | Delete surrounding math delimiters |
| `dsc` / `csc` | n | Delete / change surrounding command (`\textbf{x}` -> `x`) |
| `ie` / `ae` | o, v | Inner / around environment |
| `i$` / `a$` | o, v | Inner / around math |
| `]]` / `[[` | n, v, o | Next / previous section |
| `ys{motion}e` / `ys{motion}c` / `ys{motion}$` | n | Surround with environment / command / `$` (nvim-surround) |
| `<leader>tx` | n | Launch TeXpresso on current file |

## Notes

- Source of truth: `lua/mappings.lua`, `lua/plugins/init.lua` (`keys`),
  `lua/plugins/configs/lspconfig.lua` and `lua/plugins/configs/blink.lua`.
  Inside Neovim, `:map <leader>` or `:Telescope keymaps` shows what's actually bound.
