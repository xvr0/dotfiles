require("nvim-treesitter").install {
  "c", "lua", "vim", "vimdoc", "query", "latex", "markdown", "systemverilog",
}

vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    vim.wo.foldmethod = "expr"
    vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"

    -- LaTeX keeps the built-in syntax: it conceals \alpha -> α etc. (g:tex_conceal);
    -- the parser still runs for folds and lua/latex_edit.lua
    if args.match == "tex" or args.match == "latex" then return end
    pcall(vim.treesitter.start)
  end,
})
