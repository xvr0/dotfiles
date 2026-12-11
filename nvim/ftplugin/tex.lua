-- LaTeX without vimtex: built-in syntax (keeps conceal, see g:tex_conceal),
-- treesitter for text objects / surroundings (lua/latex_edit.lua),
-- latexmk + zathura (lua/latex_watch.lua), texlab for completion and errors.
vim.opt_local.conceallevel = 2
require("latex_edit").setup(0)
