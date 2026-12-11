-- Reload buffers that another program (e.g. Claude) changed on disk.
-- For git-tracked files the buffer's *old* contents are written to the index
-- just before reloading, so gitsigns shows the external edits as unstaged hunks
-- (]c / [c, <leader>gp to preview, <leader>gr to revert).
vim.o.autoread = true

local function git(args, cwd, stdin)
  local res = vim.system(vim.list_extend({ "git" }, args), { cwd = cwd, stdin = stdin, text = true }):wait()
  return res.code == 0 and vim.trim(res.stdout) or nil
end

-- Write the buffer's current (pre-reload) contents into the git index.
local function stage_old_contents(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  local root = vim.fs.root(path, ".git")
  if not root then return end
  local rel = vim.fs.relpath(root, path)
  -- only files git already tracks; "<mode> <hash> <stage>\t<path>"
  local entry = git({ "ls-files", "-s", "--", rel }, root)
  local mode = entry and entry:match "^(%d+)"
  if not mode then return end

  local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  if vim.bo[buf].eol then text = text .. "\n" end
  local hash = git({ "hash-object", "-w", "--stdin", "--path", rel }, root, text)
  if hash then git({ "update-index", "--cacheinfo", mode .. "," .. hash .. "," .. rel }, root) end
end

local group = vim.api.nvim_create_augroup("AutoReload", { clear = true })

vim.api.nvim_create_autocmd("FileChangedShell", {
  group = group,
  callback = function(args)
    local reason = vim.v.fcs_reason
    if reason == "deleted" then
      vim.v.fcs_choice = ""
      vim.notify("File deleted on disk: " .. args.file, vim.log.levels.WARN)
    elseif reason == "conflict" or vim.bo[args.buf].modified then
      vim.v.fcs_choice = "ask" -- unsaved edits: let me decide
    else
      if reason == "changed" then stage_old_contents(args.buf) end
      vim.v.fcs_choice = "reload"
    end
  end,
})

vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "TermLeave" }, {
  group = group,
  callback = function()
    if vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then vim.cmd "silent! checktime" end
  end,
})

vim.keymap.set("n", "<leader>E", "<cmd>checktime %<CR>", { desc = "Reload buffer from disk" })
