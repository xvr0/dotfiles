local lint = require "lint"

lint.linters_by_ft = {
  systemverilog = { "verilator" },
  verilog = { "verilator" },
}

local verilator_args = { "--lint-only", "--bbox-sys", "--bbox-unsup" }

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  group = vim.api.nvim_create_augroup("UserLint", {}),
  callback = function(ev)
    -- nearest verilator.f upwards holds -y <rtl dir> etc., so instantiated
    -- modules get resolved and port mismatches are reported
    local f = vim.fs.find("verilator.f", { upward = true, path = vim.fs.dirname(ev.file) })[1]
    lint.linters.verilator.args = vim.list_extend(vim.list_slice(verilator_args), f and { "-F", f } or { "-Wall" })
    lint.try_lint()
  end,
})
