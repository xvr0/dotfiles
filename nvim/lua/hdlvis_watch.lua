-- vimtex-like workflow for SystemVerilog: `hdlvis --watch` in the background + zathura.
-- hdlvis re-renders the RTL schematic every time the file is written.
-- Calling toggle() on a file that is already being watched stops the watcher.
local M = {}

local jobs = {} -- full_path -> job id

local function hdlvis_cmd()
  if vim.fn.executable "hdlvis" == 1 then return "hdlvis" end
  return vim.fn.expand "~/hdlvis/bin/hdlvis"
end

local function open_viewer(pdf)
  local tries = 0
  local timer = vim.uv.new_timer()
  -- wait for the first render to produce the pdf (up to ~10s)
  timer:start(0, 200, vim.schedule_wrap(function()
    tries = tries + 1
    if vim.fn.filereadable(pdf) == 1 then
      timer:stop()
      timer:close()
      vim.fn.jobstart({ "zathura", pdf }, { detach = true })
    elseif tries > 50 then
      timer:stop()
      timer:close()
      vim.notify("hdlvis: no PDF produced (check :messages)", vim.log.levels.WARN)
    end
  end))
end

function M.toggle()
  vim.cmd "w"
  local src = vim.fn.expand "%:p"
  local dir = vim.fn.stdpath "cache" .. "/hdlvis"
  vim.fn.mkdir(dir, "p")
  local pdf = dir .. "/" .. vim.fn.expand "%:t:r" .. ".pdf"

  if jobs[src] then
    vim.fn.jobstop(jobs[src])
    vim.notify("hdlvis stopped", vim.log.levels.INFO)
    return
  end

  local job = vim.fn.jobstart({ hdlvis_cmd(), "--watch", src, "-o", pdf }, {
    on_stdout = function(_, data)
      for _, line in ipairs(data) do
        -- the error text itself is drawn into the PDF; just flag it here
        if line:match "^%[hdlvis%] error" then
          vim.notify("hdlvis: render failed, see viewer", vim.log.levels.WARN)
        end
      end
    end,
    on_stderr = function(_, data)
      local msg = vim.trim(table.concat(data, "\n"))
      if msg ~= "" then vim.notify("hdlvis: " .. msg, vim.log.levels.ERROR) end
    end,
    on_exit = function(_, code)
      jobs[src] = nil
      if code ~= 0 and code ~= 143 then
        vim.notify("hdlvis exited with code " .. code, vim.log.levels.WARN)
      end
    end,
  })

  if job <= 0 then
    vim.notify("Failed to start hdlvis. Is ~/hdlvis/bin/hdlvis there?", vim.log.levels.ERROR)
    return
  end
  jobs[src] = job
  vim.notify("hdlvis started (renders on :w)", vim.log.levels.INFO)
  open_viewer(pdf)
end

return M
