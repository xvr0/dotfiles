-- Insert-mode counterpart of fzf's Ctrl+T in zsh: pick a file or folder below
-- nvim's cwd and insert its path at the cursor.
--   <CR>    relative to the cwd
--   <M-CR>  relative to the folder of the current file (typst/LaTeX includes)
local M = {}

-- relative path from dir to path, with ../ where needed (both absolute)
local function relative(path, dir)
  local up = ""
  while dir ~= "/" do
    local rel = vim.fs.relpath(dir, path)
    if rel then return up .. rel end
    dir, up = vim.fs.dirname(dir), up .. "../"
  end
  return path
end

function M.pick()
  local actions = require "telescope.actions"
  local state = require "telescope.actions.state"
  local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  local cwd = vim.fn.getcwd()
  local name = vim.api.nvim_buf_get_name(buf)
  local file_dir = name ~= "" and vim.fs.dirname(name) or cwd

  local picked
  -- runs whenever the picker closes, so cancelling also lands back in insert mode
  local function resume()
    vim.schedule(function()
      if picked then vim.api.nvim_buf_set_text(buf, row - 1, col, row - 1, col, { picked }) end
      vim.api.nvim_set_current_win(win)
      local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1]
      local after = col + #(picked or "")
      vim.api.nvim_win_set_cursor(win, { row, after })
      vim.cmd(after >= #line and "startinsert!" or "startinsert")
    end)
  end

  local function insert(from_file)
    return function(prompt_bufnr)
      local entry = state.get_selected_entry()
      if entry then
        picked = entry[1]:gsub("/$", "")
        if from_file then picked = relative(vim.fs.joinpath(cwd, picked), file_dir) end
      end
      actions.close(prompt_bufnr)
    end
  end

  require("telescope.builtin").find_files {
    prompt_title = "Insert path",
    find_command = { "fd", "--hidden", "--exclude", ".git", "--color", "never" },
    attach_mappings = function(_, map)
      actions.close:enhance { post = resume }
      actions.select_default:replace(insert(false))
      map({ "i", "n" }, "<M-CR>", insert(true))
      return true
    end,
  }
end

return M
