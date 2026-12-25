-- Status line in the style of i3bar / the tmux bar: round "pills" at both ends
-- (mode left, position right), transparent in between. Colors come from the
-- active colorscheme (theme "auto"), so `themectl` switches follow along.

local function theme()
  local t = vim.deepcopy(require "lualine.themes.auto")
  for _, mode in pairs(t) do
    if mode.c then mode.c.bg = "NONE" end   -- transparent middle
  end
  return t
end

local function setup()
  -- groups without a background fall back to StatusLine's, so clear that too
  for _, name in ipairs { "StatusLine", "StatusLineNC" } do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    hl.bg = nil
    vim.api.nvim_set_hl(0, name, hl)
  end
  require("lualine").setup {
    options = {
      theme = theme(),
      globalstatus = true,                    -- one bar, like laststatus = 3
      component_separators = "",
      section_separators = { left = "\u{e0b4}", right = "\u{e0b6}" },
    },
    sections = {
      lualine_a = { { "mode", separator = { left = "\u{e0b6}" }, right_padding = 2 } },
      lualine_b = { "branch", "diff" },
      lualine_c = { "filename", "diagnostics" },
      lualine_x = { "filetype" },
      lualine_y = { "progress" },
      lualine_z = { { "location", separator = { right = "\u{e0b4}" }, left_padding = 2 } },
    },
  }
end

setup()
-- rebuild on every colorscheme change (themectl -> SIGUSR1 -> :colorscheme)
vim.api.nvim_create_autocmd("ColorScheme", { callback = setup })
