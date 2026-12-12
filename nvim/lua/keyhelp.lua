-- Searchable keybind help: every table row of KEYBINDS.md (own maps and Vim
-- basics) in a Telescope picker. <CR> runs the key, <Esc> just closes.
-- To add something to the search, add a row to KEYBINDS.md.
local M = {}

-- { key, keys (whole cell), modes, action, section } for each key in the file
local function read_entries()
  local entries, section, has_mode = {}, "", false
  for line in io.lines(vim.fn.stdpath "config" .. "/KEYBINDS.md") do
    local heading = line:match "^#+ (.+)"
    if heading then
      section = heading:gsub("%s*%(.*", "")
    elseif line:match "^| Key " then
      has_mode = line:match "^| Key | Mode " ~= nil
    elseif line:match "^| `" then
      local cells = {}
      for cell in (line:gsub("\\|", "\1")):gmatch "|([^|]+)" do
        cells[#cells + 1] = vim.trim((cell:gsub("\1", "|")))
      end
      local modes = has_mode and cells[2] or "i" -- only the completion table has no mode
      local action = (cells[has_mode and 3 or 2] or ""):gsub("`", "")
      local keys = cells[1]:gsub("`", "")
      for key in cells[1]:gmatch "`([^`]+)`" do
        entries[#entries + 1] = { key = key, keys = keys, modes = modes, action = action, section = section }
      end
    end
  end
  return entries
end

local function run(item, from_visual)
  local visual = from_visual and item.modes:find "v" ~= nil
  if not visual and not item.modes:find "n" then
    local names = { v = "visual", i = "insert", t = "terminal", o = "operator-pending" }
    local mode = names[item.modes:match "%a"] or item.modes
    return vim.notify(("%s only works in %s mode: %s"):format(item.key, mode, item.action))
  end
  if item.section == "LaTeX" and vim.bo.filetype ~= "tex" then
    return vim.notify(item.key .. " only works in LaTeX files")
  end
  -- stop before a placeholder like {motion}, you type the rest; `:` commands are
  -- left in the command line for you to complete and confirm
  local keys = item.key:gsub("{%a+}.*", "")
  vim.api.nvim_feedkeys((visual and "gv" or "") .. vim.keycode(keys), "mt", false)
end

function M.open()
  local from_visual = vim.fn.mode():match "[vV\22]" ~= nil
  if from_visual then vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false) end

  local actions = require "telescope.actions"
  local displayer = require("telescope.pickers.entry_display").create {
    separator = "  ",
    items = { { width = 18 }, { width = 4 }, { width = 18 }, { remaining = true } },
  }
  require("telescope.pickers")
    .new({}, {
      prompt_title = "Keybinds (Enter runs, Esc closes)",
      layout_config = { width = 0.9 },
      finder = require("telescope.finders").new_table {
        results = read_entries(),
        entry_maker = function(item)
          -- `J` / `K` rows: show which key of the pair the action words refer to
          local action = item.key == item.keys and item.action or item.action .. "  (" .. item.keys .. ")"
          return {
            value = item,
            ordinal = table.concat({ item.key, item.section, action }, " "),
            display = function()
              return displayer {
                { item.key, "Special" },
                { item.modes, "Comment" },
                { item.section, "Comment" },
                action,
              }
            end,
          }
        end,
      },
      -- every typed word has to occur: fuzzy matching is too noisy on sentences
      sorter = require("telescope.sorters").get_substr_matcher(),
      attach_mappings = function(prompt_bufnr, map)
        map("i", "<Esc>", actions.close)
        actions.select_default:replace(function()
          local entry = require("telescope.actions.state").get_selected_entry()
          actions.close(prompt_bufnr)
          if entry then vim.schedule(function() run(entry.value, from_visual) end) end
        end)
        return true
      end,
    })
    :find()
end

return M
