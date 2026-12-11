require("kanagawa").setup {
  compile = false,
  undercurl = true,
  commentStyle = { italic = true },
  functionStyle = {},
  keywordStyle = { italic = true },
  statementStyle = { bold = true },
  typeStyle = {},
  transparent = true, -- do not set background color
  dimInactive = false,
  terminalColors = true,
  theme = "wave",
  background = { dark = "wave", light = "lotus" },

  colors = {
    theme = {
      all = { ui = { bg_gutter = "none" } }, -- no distinct background for line numbers
    },
  },

  overrides = function(colors)
    local theme = colors.theme
    return {
      -- completion popup menu
      Pmenu = { fg = theme.ui.shade0, bg = theme.ui.bg_p1 },
      PmenuSel = { fg = "NONE", bg = theme.ui.bg_p2 },
      PmenuSbar = { bg = theme.ui.bg_m1 },
      PmenuThumb = { bg = theme.ui.bg_p2 },

      -- transparent floating windows (hover docs etc.)
      NormalFloat = { bg = "none" },
      FloatBorder = { bg = "none" },
      FloatTitle = { bg = "none" },
      NormalDark = { fg = theme.ui.fg_dim, bg = theme.ui.bg_m3 },
      LazyNormal = { bg = theme.ui.bg_m3, fg = theme.ui.fg_dim },
      MasonNormal = { bg = theme.ui.bg_m3, fg = theme.ui.fg_dim },

      -- borderless telescope
      TelescopeTitle = { fg = theme.ui.special, bold = true },
      TelescopePromptNormal = { bg = theme.ui.bg_p1 },
      TelescopePromptBorder = { fg = theme.ui.bg_p1, bg = theme.ui.bg_p1 },
      TelescopeResultsNormal = { fg = theme.ui.fg_dim, bg = theme.ui.bg_m1 },
      TelescopeResultsBorder = { fg = theme.ui.bg_m1, bg = theme.ui.bg_m1 },
      TelescopePreviewNormal = { bg = theme.ui.bg_dim },
      TelescopePreviewBorder = { bg = theme.ui.bg_dim, fg = theme.ui.bg_dim },

      -- bufferline
      BufferLineFill = { bg = theme.ui.bg },
      BufferLineBackground = { bg = theme.ui.bg_m3 },
    }
  end,
}

-- follow the system theme written by ~/.scripts/themectl
local theme_file = vim.fn.expand "~/.local/state/theme/nvim.lua"

local function apply_system_theme()
  local ok, theme = pcall(dofile, theme_file)
  if not ok or type(theme) ~= "table" then
    theme = { background = "dark", colorscheme = "kanagawa" }
  end
  vim.o.background = theme.background
  vim.cmd.colorscheme(theme.colorscheme)
end

apply_system_theme()

-- `themectl <name>` sends SIGUSR1 to every nvim -> switch live
vim.api.nvim_create_autocmd("Signal", {
  pattern = "SIGUSR1",
  callback = function()
    vim.schedule(apply_system_theme)
  end,
})
