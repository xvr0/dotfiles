-- Save a buffer shortly after edits stop, so a watching compiler
-- (typst watch, latexmk -pvc via vimtex) recompiles near-live.
local M = {}

M.delay = 500 -- ms of idle time before saving

-- Start auto-saving `buf`. `cond` (optional) runs in the buffer before each
-- save; nothing is saved while it returns false. Returns a function that stops it.
function M.enable(buf, cond)
  local timer = vim.uv.new_timer()
  local group = vim.api.nvim_create_augroup("autosave_" .. buf, { clear = true })
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    buffer = buf,
    callback = function()
      timer:stop()
      timer:start(M.delay, 0, vim.schedule_wrap(function()
        if not (vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].modified) then return end
        vim.api.nvim_buf_call(buf, function()
          if cond == nil or cond() then vim.cmd "silent! noautocmd update" end
        end)
      end))
    end,
  })
  local stopped = false
  return function()
    if stopped then return end
    stopped = true
    pcall(vim.api.nvim_del_augroup_by_id, group)
    timer:stop()
    timer:close()
  end
end

-- Save `buf` line by line: on Enter (just before the line break goes in), on
-- leaving insert mode and after pasting lines. Never while the cursor is on an
-- empty line: in LaTeX a blank line inside align & co. is an error.
-- Like above without autocmds, so nothing reformats the text while typing.
function M.on_newline(buf)
  local function save()
    if vim.bo[buf].buftype ~= "" or not vim.bo[buf].modified then return end
    if vim.api.nvim_get_current_line():match "^%s*$" then return end
    vim.cmd "silent! noautocmd update"
  end

  local group = vim.api.nvim_create_augroup("autosave_newline_" .. buf, { clear = true })
  vim.api.nvim_create_autocmd("InsertLeave", { group = group, buffer = buf, callback = save })
  local count = vim.api.nvim_buf_line_count(buf)
  vim.api.nvim_create_autocmd("TextChanged", {
    group = group,
    buffer = buf,
    callback = function()
      local now = vim.api.nvim_buf_line_count(buf)
      if now > count then save() end
      count = now
    end,
  })

  -- `key` is what is left after mappings: no Enter if it accepted a completion
  local ns = vim.api.nvim_create_namespace("autosave_newline_" .. buf)
  vim.on_key(function(key)
    if not vim.api.nvim_buf_is_valid(buf) then return vim.on_key(nil, ns) end
    if key == "\r" and vim.api.nvim_get_current_buf() == buf and vim.api.nvim_get_mode().mode == "i" then save() end
  end, ns)
end

return M
