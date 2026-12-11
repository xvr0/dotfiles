-- vimtex-like workflow for typst: `typst watch` in the background + zathura viewer.
-- Calling toggle() on a file that is already being watched stops the watcher.
local M = {}

local jobs = {} -- full_path -> job id
local stop_autosave = {} -- full_path -> cleanup fn

local function open_viewer(pdf)
  local tries = 0
  local timer = vim.uv.new_timer()
  -- wait for the first compile to produce the pdf (up to ~10s)
  timer:start(0, 200, vim.schedule_wrap(function()
    tries = tries + 1
    if vim.fn.filereadable(pdf) == 1 then
      timer:stop()
      timer:close()
      vim.fn.jobstart({ "zathura", pdf }, { detach = true })
    elseif tries > 50 then
      timer:stop()
      timer:close()
      vim.notify("typst: no PDF produced (check :messages)", vim.log.levels.WARN)
    end
  end))
end

function M.toggle()
  vim.cmd "w"
  local src = vim.fn.expand "%:p"
  local pdf = vim.fn.expand "%:p:r" .. ".pdf"

  if jobs[src] then
    vim.fn.jobstop(jobs[src])
    vim.notify("typst watch stopped", vim.log.levels.INFO)
    return
  end

  local job = vim.fn.jobstart({ "typst", "watch", src, pdf }, {
    stderr_buffered = false,
    on_stderr = function(_, data)
      for _, line in ipairs(data) do
        -- strip ANSI codes; surface compile errors only
        line = line:gsub("\27%[[%d;]*%a", "")
        if line:match "^error" then vim.notify("typst: " .. line, vim.log.levels.ERROR) end
      end
    end,
    on_exit = function(_, code)
      jobs[src] = nil
      if stop_autosave[src] then
        stop_autosave[src]()
        stop_autosave[src] = nil
      end
      if code ~= 0 and code ~= 143 then
        vim.notify("typst watch exited with code " .. code, vim.log.levels.WARN)
      end
    end,
  })

  if job <= 0 then
    vim.notify("Failed to start typst. Is it on your PATH?", vim.log.levels.ERROR)
    return
  end
  jobs[src] = job
  stop_autosave[src] = require("autosave").enable(vim.api.nvim_get_current_buf())
  vim.notify("typst watch started", vim.log.levels.INFO)
  open_viewer(pdf)
end

return M
