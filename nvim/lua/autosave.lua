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

return M
