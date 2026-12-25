-- Buffer tabs as round "pills" (like lualine, tmux, yazi and i3bar): half-circle
-- glyphs as separators, drawn in the tab's own color on the bar's background.
-- Colors are derived from bufferline's defaults for the current colorscheme, so
-- they follow `themectl` switches.

local function bg_of(name)
  local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
  return hl.bg and string.format("#%06x", hl.bg) or nil
end

-- called before bufferline loads (plugins/init.lua)
local function patch_glyphs()
  require("bufferline.constants").sep_chars.slant = { "\u{e0b4} ", "\u{e0b6}" } -- { after tab (+ gap to the next), before tab }

  -- With slant styles bufferline puts a one-space "indicator" right after the left
  -- separator, without a highlight of its own, so it takes the cap's colors and
  -- shows as a gap between cap and tab. Give only that function an empty spacer.
  -- If bufferline changes this function, nothing is patched and the gap returns.
  local function find(fn, target, seen, depth) -- search the closures' upvalues
    if depth > 5 or seen[fn] then return end
    seen[fn] = true
    for i = 1, 200 do
      local name, v = debug.getupvalue(fn, i)
      if not name then return end
      if type(v) == "function" then
        if name == target then return v end
        local r = find(v, target, seen, depth + 1)
        if r then return r end
      end
    end
  end
  local add_indicator
  for _, fn in pairs(require "bufferline.ui") do
    if type(fn) == "function" then add_indicator = add_indicator or find(fn, "add_indicator", {}, 0) end
  end
  if not add_indicator then return end
  for i = 1, 200 do
    local name = debug.getupvalue(add_indicator, i)
    if not name then return end
    if name == "padding" then
      local padding = ""
      debug.upvaluejoin(add_indicator, i, function() return padding end, 1)
      return
    end
  end
end

local M = {
  options = {
    themable = true,
    -- "slant" is the only style that puts a separator on both sides of every tab, in
    -- that tab's colors; patch_glyphs swaps its glyphs for half circles
    separator_style = "slant",
    indicator = { style = "none" },
    offsets = {
      { filetype = "NvimTree", highlight = "NvimTreeNormal" },
    },
  },
  highlights = function(defaults)
    -- own colors: with a transparent Normal bufferline can't derive its tab shades
    local other = bg_of "TabLine" or bg_of "StatusLine"
    local current = bg_of "CursorLine" or other
    local h = vim.deepcopy(defaults.highlights)
    local bar = h.fill and h.fill.bg or "NONE"   -- behind the caps: same as the empty bar
    for name, spec in pairs(h) do
      spec.bg = name:match "selected$" and current or other
    end
    h.fill = vim.tbl_extend("force", h.fill or {}, { bg = bar })
    -- separator glyph = tab color on the bar's background -> round tab ends
    h.separator = { fg = other, bg = bar }
    h.separator_visible = { fg = other, bg = bar }
    h.separator_selected = { fg = current, bg = bar }
    h.offset_separator = { fg = h.fill.fg, bg = bar }
    return h
  end,
}

return function()
  patch_glyphs()
  return M
end
