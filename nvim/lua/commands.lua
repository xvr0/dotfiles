-- mason, write correct names only
vim.api.nvim_create_user_command("MasonInstallAll", function()
  vim.cmd "MasonInstall pyright css-lsp html-lsp lua-language-server typescript-language-server stylua prettier"
end, {})

-- live RTL schematic of the current SystemVerilog/VHDL module (hdlvis + zathura, redraws on :w)
vim.api.nvim_create_user_command("HDLpreview", function() require("hdlvis_watch").toggle() end,
  { desc = "Toggle live hdlvis RTL schematic" })
