# Neovim keybinds

Leader is `<Space>`. Local leader is `ö` (used by the LaTeX keys).
Modes: **n** normal, **v** visual, **i** insert, **t** terminal.

## General

| Key | Mode | Action |
|---|---|---|
| `<leader><leader>` | n, v | Search this file (keybind help): `<CR>` runs the key, `<Esc>` closes |
| `<C-s>` | n | Save |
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
| `<leader>bd` | n | Close (delete) buffer, keep the window |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | n | Move between splits and tmux panes (vim-tmux-navigator) |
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
| `<C-t>` | i | Insert path of a file/folder below nvim's cwd: `<CR>` relative to cwd, `<M-CR>` relative to the current file (replaces the built-in indent) |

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
| `<leader>T` | n | Not in tmux yet: move this nvim into a new tmux session (session restored in a new kitty window, old window closed; refuses with unsaved buffers, terminal buffers are dropped) |

## Claude in another tmux window (`lua/claude_send.lua`)

Types a request into the `claude` already running in this tmux session and submits it; you stay in nvim.
Saves all buffers first.

| Key | Mode | Action |
|---|---|---|
| `<leader>aa` | n | Ask about the current line (sends path, line number, line) |
| `<leader>aa` | v | Ask about the selection (sends path, line range, selected code) |
| `<leader>af` | n | Ask about the current file (sends only the path) |
| `<leader>ae` | n | Ask about all errors and warnings in the file (sends path and the diagnostics, not the code) |
| `<leader>ae` | v | Same, only for the selected lines |
| `<leader>ap` | n, v | Translate the pseudocode / foreign code at the cursor (or selected) into the file's language; sent right away, no prompt |
| `<leader>at` | n, v | Same translation without the agent (`lua/claude_translate.lua`): one bare Sonnet call replaces the line / selected lines in place, `u` undoes; needs no running claude or tmux, does not save |
| `<leader>ai` | n, v | Implement the comment/TODO at the cursor (or selected); sent right away, no prompt |
| `<leader>ag` | n | General request, no context sent (slash commands like `/compact` work too) |

## LaTeX

No vimtex: `lua/latex_watch.lua` (latexmk + zathura), `lua/latex_edit.lua` (treesitter edits),
texlab LSP for completion, errors and symbols. Engine per file: `% !TeX program = xelatex`
(default lualatex); sub-files: `% !TeX root = main.tex`. Ctrl-click in zathura jumps to the source.
The file is saved on Enter (before the line break) and on leaving insert mode, but not while the
cursor is on an empty line, so a running compile updates while you write.

| Key | Mode | Action |
|---|---|---|
| `<leader>x` / `öll` | n | Start/stop continuous compile (recompiles on save, zathura opens after the first build) |
| `ölv` | n | Forward search: show cursor position in zathura |
| `ölc` | n | Clean aux files (`latexmk -c`) |
| `öle` | n | Errors/warnings in the location list |
| `ölt` | n | Table of contents (document symbols) |
| `öb` / `öi` / `öe` | n, v | Toggle `\textbf` / `\textit` / `\emph` on word or selection (`\mathbf`, `\mathit`, `\mathrm` in math; bold symbols like `\alpha`: `\symbf` with unicode-math, else `\bm` / `\boldsymbol`) |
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

## Vim basics

Built into Vim, listed so `<leader><leader>` finds them.

| Key | Mode | Action |
|---|---|---|
| `yy` | n | Yank (copy) line |
| `y{motion}` | n | Yank (copy) over a motion, e.g. yw word, y$ to end of line |
| `yiw` | n | Yank (copy) word under cursor |
| `yi{char}` | n | Yank (copy) inside brackets/quotes, e.g. yi( yi" |
| `yip` | n | Yank (copy) paragraph |
| `Y` | n | Yank (copy) to end of line |
| `y` | v | Yank (copy) selection |
| `"+y` | n, v | Yank (copy) to system clipboard |
| `"+p` | n, v | Paste (put) from system clipboard |
| `p` | n, v | Paste (put) after cursor / over selection |
| `P` | n | Paste (put) before cursor |
| `"0p` | n, v | Paste (put) last yank, ignoring deletes |
| `dd` | n | Delete (cut) line |
| `d{motion}` | n | Delete (cut) over a motion, e.g. dw word |
| `D` | n | Delete (cut) to end of line |
| `diw` | n | Delete (cut) word under cursor |
| `di{char}` | n | Delete (cut) inside brackets/quotes, e.g. di( di" |
| `d` | v | Delete (cut) selection |
| `x` | n | Delete character under cursor |
| `"_dd` | n | Delete line without yanking it (black hole register) |
| `cc` | n | Change (replace) line |
| `ciw` | n | Change (replace) word under cursor |
| `ci{char}` | n | Change (replace) inside brackets/quotes, e.g. ci( ci" |
| `C` | n | Change (replace) to end of line |
| `r{char}` | n | Replace single character |
| `.` | n | Repeat last change |
| `u` | n | Undo |
| `<C-r>` | n | Redo |
| `J` | n | Join line below to current line |
| `>>` | n | Indent line |
| `<<` | n | Unindent line |
| `>` | v | Indent selection |
| `<` | v | Unindent selection |
| `==` | n | Auto-indent line |
| `gg=G` | n | Auto-indent whole file |
| `gcc` | n | Toggle comment on line |
| `gc` | v | Toggle comment on selection |
| `~` | n, v | Toggle upper / lower case |
| `gU{motion}` | n | Make uppercase over a motion |
| `gu{motion}` | n | Make lowercase over a motion |
| `<C-x>` | n | Decrement number |
| `i` | n | Insert before cursor |
| `a` | n | Insert (append) after cursor |
| `I` | n | Insert at start of line |
| `A` | n | Insert (append) at end of line |
| `o` | n | Insert new line below |
| `O` | n | Insert new line above |
| `v` | n | Select characters (visual mode) |
| `V` | n | Select lines (visual line mode) |
| `<C-v>` | n | Select block / columns (visual block mode, multi-line edit with I or A) |
| `gv` | n | Select the last selection again |
| `ggVG` | n | Select whole file |
| `viw` | n | Select word under cursor |
| `gg` | n | Go to start (top) of file |
| `G` | n | Go to end (bottom) of file |
| `:{number}` | n | Go to line number |
| `0` | n | Go to start of line |
| `^` | n | Go to first non-blank of line |
| `$` | n | Go to end of line |
| `w` | n, v | Go to next word |
| `b` | n, v | Go to previous word |
| `e` | n, v | Go to end of word |
| `f{char}` | n, v | Go to next given character in line (; repeats) |
| `t{char}` | n, v | Go to just before next given character in line |
| `%` | n, v | Go to matching bracket |
| `{` | n, v | Go to previous paragraph / empty line |
| `}` | n, v | Go to next paragraph / empty line |
| `<C-d>` | n, v | Scroll half page down |
| `<C-u>` | n, v | Scroll half page up |
| `zz` | n | Scroll so the cursor line is centered |
| `<C-o>` | n | Jump back to previous position |
| `<C-i>` | n | Jump forward again |
| `m{char}` | n | Set mark (bookmark) with a letter |
| `'{char}` | n | Jump to mark (bookmark) |
| `/` | n | Search forward |
| `?` | n | Search backward |
| `n` | n | Search: next match |
| `N` | n | Search: previous match |
| `*` | n | Search word under cursor |
| `:%s/{old}/new/g` | n | Search and replace (substitute) in whole file |
| `q{char}` | n | Record macro into a letter, q stops |
| `@{char}` | n | Run macro |
| `@@` | n | Run last macro again |
| `za` | n | Toggle fold |
| `zR` | n | Open all folds |
| `zM` | n | Close all folds |
| `<C-w>v` | n | Split window vertically (side by side) |
| `<C-w>s` | n | Split window horizontally (stacked) |
| `<C-w>c` | n | Close window / split |
| `<C-w>=` | n | Make windows / splits equal size |
| `gx` | n | Open link or file under cursor in system app |
| `gf` | n | Go to file under cursor |
| `:w` | n | Save (write) file |
| `:wa` | n | Save (write) all files |
| `:q` | n | Quit window |
| `:qa!` | n | Quit everything without saving |
| `ZZ` | n | Save and quit |

## Notes

- `<leader><leader>` reads the tables in this file (`lua/keyhelp.lua`): add a row to make it searchable.
- Source of truth: `lua/mappings.lua`, `lua/plugins/init.lua` (`keys`),
  `lua/plugins/configs/lspconfig.lua` and `lua/plugins/configs/blink.lua`.
  Inside Neovim, `:map <leader>` or `:Telescope keymaps` shows what's actually bound.
