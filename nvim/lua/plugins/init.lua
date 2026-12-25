return {
  { "nvim-lua/plenary.nvim", lazy = true },

  -------------------------------
  -- UI
  -------------------------------
  {
    "rebelot/kanagawa.nvim",
    priority = 1000,
    config = function()
      require "plugins.configs.kanagawa"
    end,
  },
  {
    -- used by `themectl solarized-dark|solarized-light` (loaded on :colorscheme solarized)
    "maxmx03/solarized.nvim",
    lazy = true,
    opts = { transparent = { enabled = true } },
  },
  { "nvim-tree/nvim-web-devicons", opts = {} },
  {
    "nvim-lualine/lualine.nvim",
    config = function()
      require "plugins.configs.lualine"
    end,
  },
  { "akinsho/bufferline.nvim", opts = function() return require "plugins.configs.bufferline"() end },
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      on_attach = function(bufnr)
        local gs = require "gitsigns"
        local function map(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
        end
        -- in diff mode keep vim's native ]c / [c
        map("]c", function()
          if vim.wo.diff then
            vim.cmd.normal { "]c", bang = true }
          else
            gs.nav_hunk "next"
          end
        end, "Next git change")
        map("[c", function()
          if vim.wo.diff then
            vim.cmd.normal { "[c", bang = true }
          else
            gs.nav_hunk "prev"
          end
        end, "Previous git change")
        map("<leader>gn", function() gs.nav_hunk "next" end, "Next git change")
        map("<leader>gN", function() gs.nav_hunk "prev" end, "Previous git change")
        map("<leader>gp", gs.preview_hunk, "Preview git change")
        map("<leader>gr", gs.reset_hunk, "Revert git change")
      end,
    },
  },
  {
    "nvimdev/indentmini.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {},
  },
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      image = {
        enabled = true,
        doc = { enabled = false }, -- no automatic inline rendering in typst/markdown/latex
      },
    },
  },

  -------------------------------
  -- Navigation
  -------------------------------
  "christoomey/vim-tmux-navigator", -- <C-h/j/k/l> across nvim splits and tmux panes
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    opts = require "plugins.configs.telescope",
  },
  { "rbgrouleff/bclose.vim" },

  -------------------------------
  -- Editing
  -------------------------------
  -- ds( delete, cs([ change, ysiw( wrap, visual S( wrap selection
  { "kylechui/nvim-surround", version = "^3.0.0", event = "VeryLazy", opts = {} },

  -------------------------------
  -- Treesitter / LSP / formatting
  -------------------------------
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    config = function()
      require "plugins.configs.treesitter"
    end,
  },
  {
    "williamboman/mason.nvim",
    build = ":MasonUpdate",
    cmd = { "Mason", "MasonInstall" },
    opts = {},
  },
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "plugins.configs.lspconfig"
    end,
  },
  {
    "stevearc/conform.nvim",
    opts = require "plugins.configs.conform",
  },
  {
    -- Verilator lint on save for (System)Verilog; picks up the nearest verilator.f
    "mfussenegger/nvim-lint",
    ft = { "systemverilog", "verilog" },
    config = function()
      require "plugins.configs.lint"
    end,
  },
  {
    -- LSP for code embedded in typst files
    "jmbuhr/otter.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    config = function()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "typst",
        callback = function()
          require("otter").activate({ "python", "julia", "matlab" }, true, true, nil)
        end,
      })
    end,
  },

  -------------------------------
  -- Completion & snippets (loaded on InsertEnter)
  -------------------------------
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = "InsertEnter",
    dependencies = {
      "rafamadriz/friendly-snippets",
      {
        "L3MON4D3/LuaSnip",
        config = function()
          local snips = vim.fn.stdpath "config" .. "/snips"
          require("luasnip.loaders.from_vscode").lazy_load { exclude = { "vhdl" } }
          require("luasnip.loaders.from_vscode").lazy_load { paths = { snips } }
          require("luasnip.loaders.from_lua").lazy_load { paths = snips }
        end,
      },
      { "windwp/nvim-autopairs", opts = {} },
    },
    -- function so the config file is only read when blink actually loads
    opts = function()
      return require "plugins.configs.blink"
    end,
  },

  -------------------------------
  -- LaTeX
  -------------------------------
  {
    "let-def/texpresso.vim",
    ft = { "tex", "latex" },
    keys = {
      { "<leader>tx", "<cmd>TeXpresso %<CR>", desc = "Launch Texpresso" },
    },
  },
}
