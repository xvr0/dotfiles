-- LaTeX workflow without vimtex: continuous `latexmk -pvc` in the background,
-- recompiling on every save, zathura with SyncTeX (forward + Ctrl-click inverse).
-- Errors also show up inline as texlab diagnostics (texlab reads the .log).
--
-- Per document (first lines of the root file):
--   % !TeX program = xelatex     engine: pdflatex | xelatex | lualatex (default)
--   % !TeX root = ../main.tex    in sub-files: compile this file instead
local M = {}

M.default_engine = "lualatex"

local engines = { pdflatex = "-pdf", xelatex = "-xelatex", lualatex = "-lualatex", luatex = "-lualatex" }
local state = {} -- root path -> { job, viewer, stopping }

local function head(path)
  local ok, lines = pcall(vim.fn.readfile, path, "", 50)
  return ok and lines or {}
end

-- value of a "% !TeX <key> = value" magic comment
local function directive(lines, key)
  for _, line in ipairs(lines) do
    local k, v = line:match "^%%%s*![Tt][Ee][Xx]%s+(%a+)%s*=%s*(.-)%s*$"
    if k and k:lower() == key then return v end
  end
end

local function has_documentclass(lines)
  for _, line in ipairs(lines) do
    if line:match "^%s*\\documentclass" then return true end
  end
end

-- The file to compile for `buf`: a "% !TeX root" directive, the file itself if it
-- has \documentclass, else a file with \documentclass next to it or one dir up.
function M.root(buf)
  local file = vim.api.nvim_buf_get_name(buf or 0)
  local dir = vim.fs.dirname(file)
  local lines = head(file)
  local root = directive(lines, "root")
  if root then
    return vim.fn.fnamemodify(root:sub(1, 1) == "/" and root or dir .. "/" .. root, ":p")
  end
  if has_documentclass(lines) then return file end
  for _, d in ipairs { dir, vim.fs.dirname(dir) } do
    for name, kind in vim.fs.dir(d) do
      local path = d .. "/" .. name
      if kind == "file" and name:match "%.tex$" and has_documentclass(head(path)) then return path end
    end
  end
  return file
end

local function pdf_of(root) return (root:gsub("%.tex$", "")) .. ".pdf" end

-- open zathura on the PDF unless one we started is still open; Ctrl-click in it
-- jumps back here (inverse search)
local function open_viewer(root)
  local s = state[root]
  if s.viewer then return end
  local editor = ("nvim --server %s --remote-expr \"v:lua.require'latex_watch'.inverse('%%{input}', %%{line})\"")
    :format(vim.v.servername)
  s.viewer = vim.fn.jobstart({ "zathura", "-x", editor, pdf_of(root) }, {
    detach = true,
    on_exit = function() s.viewer = nil end,
  })
end

-- called by zathura on Ctrl-click
function M.inverse(file, line)
  vim.schedule(function()
    if vim.fn.expand "%:p" ~= vim.fn.fnamemodify(file, ":p") then vim.cmd.edit(vim.fn.fnameescape(file)) end
    pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 })
    vim.cmd "normal! zvzz"
  end)
  return ""
end

-- forward search: show the spot under the cursor in zathura
function M.view()
  local root = M.root(0)
  local pdf = pdf_of(root)
  if vim.fn.filereadable(pdf) == 0 then
    vim.notify("latex: no PDF yet, compile first (<leader>x)", vim.log.levels.WARN)
    return
  end
  local pos = vim.api.nvim_win_get_cursor(0)
  vim.fn.jobstart({
    "zathura", "--synctex-forward", ("%d:%d:%s"):format(pos[1], pos[2] + 1, vim.fn.expand "%:p"), pdf,
  }, { detach = true })
end

function M.clean()
  local root = M.root(0)
  vim.system({ "latexmk", "-c", vim.fs.basename(root) }, { cwd = vim.fs.dirname(root) }, function(r)
    vim.schedule(function()
      vim.notify(r.code == 0 and "latex: aux files removed" or "latex: latexmk -c failed",
        r.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR)
    end)
  end)
end

function M.is_running(buf)
  local s = state[M.root(buf)]
  return s ~= nil and s.job ~= nil
end

-- start/stop continuous compilation of the current document
function M.toggle()
  vim.cmd "silent update"
  local root = M.root(0)
  state[root] = state[root] or {}
  local s = state[root]

  if s.job then
    s.stopping = true
    vim.fn.jobstop(s.job)
    return
  end

  local program = (directive(head(root), "program") or M.default_engine):lower()
  local flag = engines[program]
  if not flag then
    vim.notify(("latex: unknown TeX program '%s', using %s"):format(program, M.default_engine), vim.log.levels.WARN)
    program, flag = M.default_engine, engines[M.default_engine]
  end

  -- TeX's default error format (texlab only parses this one, not -file-line-error):
  --   ! Undefined control sequence.
  --   l.82 Fehler: \undefinedcommand
  local errors, pending, partial = {}, nil, ""
  local function flush()
    if pending then table.insert(errors, pending) end
    pending = nil
  end
  local function on_line(line)
    local msg = line:match "^! (.*)$"
    local lnum = line:match "^l%.(%d+) "
    if msg then
      flush()
      if msg ~= "Emergency stop." then pending = msg end
    elseif lnum and pending then
      pending = "l." .. lnum .. ": " .. pending
      flush()
    elseif line:match "^=== Watching for updated files" then -- one compile round is done
      flush()
      if #errors > 0 then
        vim.notify("latex: " .. table.concat(vim.list_slice(errors, 1, 3), "\n"), vim.log.levels.ERROR)
      end
      errors = {}
      if vim.fn.filereadable(pdf_of(root)) == 1 then open_viewer(root) end
    end
  end

  s.job = vim.fn.jobstart({
    "latexmk", flag, "-pvc", "-view=none", "-synctex=1", "-interaction=nonstopmode",
    "-shell-escape", vim.fs.basename(root),
  }, {
    cwd = vim.fs.dirname(root),
    on_stdout = function(_, data)
      data[1] = partial .. data[1]
      partial = table.remove(data)
      for _, line in ipairs(data) do on_line(line) end
    end,
    on_exit = function(_, code)
      s.job = nil
      if s.stopping then
        vim.notify("latex: stopped", vim.log.levels.INFO)
      else
        vim.notify("latex: latexmk exited with code " .. code, vim.log.levels.WARN)
      end
      s.stopping = nil
    end,
  })
  if s.job <= 0 then
    s.job = nil
    vim.notify("latex: failed to start latexmk", vim.log.levels.ERROR)
    return
  end

  vim.notify(("latex: compiling %s with %s"):format(vim.fs.basename(root), program), vim.log.levels.INFO)
end

return M
