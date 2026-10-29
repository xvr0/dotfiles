return {
  formatters_by_ft = {
    lua = { "stylua" },
    javascript = { "prettier" },
    python = { "black" },
    matlab = { "mh_style" },
    vhdl = { "vsg" },
    systemverilog = { "verible" },
    verilog = { "verible" },
    typst = { "injected" },
  },
  formatters = {
    verible = {
      command = vim.fn.stdpath "data" .. "/mason/bin/verible-verilog-format",
    },
    vsg = {
      prepend_args = { "-c", vim.fn.stdpath "config" .. "/.vsg.yaml" },
    },
  },
}
