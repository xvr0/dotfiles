-------------------------------
-- Keymaps (only active in buffers with an attached LSP)
-------------------------------
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", {}),
  callback = function(ev)
    vim.bo[ev.buf].omnifunc = "v:lua.vim.lsp.omnifunc"
    local function map(mode, lhs, rhs)
      vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf })
    end

    -- navigation
    map("n", "gD", vim.lsp.buf.declaration)
    map("n", "gd", vim.lsp.buf.definition)
    map("n", "gi", vim.lsp.buf.implementation)
    map("n", "<leader>D", vim.lsp.buf.type_definition)

    -- information
    map("n", "K", vim.lsp.buf.hover)
    map({ "n", "i" }, "<C-k>", vim.lsp.buf.signature_help)

    -- actions
    map("n", "<leader>rn", vim.lsp.buf.rename)
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action)
    map("n", "<leader>fm", function() vim.lsp.buf.format { async = true } end)

    -- workspace
    map("n", "<leader>wa", vim.lsp.buf.add_workspace_folder)
    map("n", "<leader>wr", vim.lsp.buf.remove_workspace_folder)
    map("n", "<leader>wl", function() print(vim.inspect(vim.lsp.buf.list_workspace_folders())) end)
  end,
})

-------------------------------
-- Capabilities (shared by all servers)
-------------------------------
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities.textDocument.completion.completionItem = {
  documentationFormat = { "markdown", "plaintext" },
  snippetSupport = true,
  preselectSupport = true,
  insertReplaceSupport = true,
  labelDetailsSupport = true,
  deprecatedSupport = true,
  commitCharactersSupport = true,
  tagSupport = { valueSet = { 1 } },
  resolveSupport = {
    properties = { "documentation", "detail", "additionalTextEdits" },
  },
}
vim.lsp.config("*", { capabilities = capabilities })

-------------------------------
-- Server specific settings
-------------------------------
local mason_bin = vim.fn.stdpath "data" .. "/mason/bin/"

vim.lsp.config("matlab_ls", {
  cmd = { mason_bin .. "matlab-language-server", "--stdio" },
  filetypes = { "matlab" },
  root_markers = { ".git" },
  workspace_required = false,
  settings = {
    matlab = {
      installPath = vim.fn.expand "~/matlab_latest",
      telemetry = false,
    },
  },
})

vim.lsp.config("vhdl_ls", {
  cmd = { mason_bin .. "vhdl_ls" },
  filetypes = { "vhdl" },
  root_markers = { "vhdl_ls.toml", ".git" },
})

vim.lsp.config("verible", {
  -- UPPER_CASE localparams are fine
  cmd = { mason_bin .. "verible-verilog-ls", "--rules_config_search", "--rules=-parameter-name-style" },
  filetypes = { "systemverilog", "verilog" },
  root_markers = { ".rules.verible_lint", "verible.filelist", ".git" },
  workspace_required = false,
  -- verible both pushes and serves pull diagnostics, which shows every one twice
  on_init = function(client)
    client.server_capabilities.diagnosticProvider = nil
  end,
})

vim.lsp.config("pyright", {
  filetypes = { "python", "ipynb" },
})

vim.lsp.config("jdtls", {
  root_markers = { "pom.xml", "gradlew", "build.gradle", ".git" },
})

-- LaTeX: completion (\ref, \cite, environments), symbols and the errors of the
-- last latexmk run (read from the .log) + chktex lints on save
vim.lsp.config("texlab", {
  -- mason's build; an old ~/.cargo/bin/texlab (4.3) comes first on PATH and panics
  cmd = { vim.fn.stdpath "data" .. "/mason/bin/texlab" },
  settings = {
    texlab = {
      chktex = { onOpenAndSave = true, onEdit = false },
    },
  },
})

vim.lsp.enable {
  "clangd",
  "jdtls",
  "julials",
  "lua_ls",
  "matlab_ls",
  "pyright",
  "texlab",
  "tinymist",
  "verible",
  "vhdl_ls",
}
