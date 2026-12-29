-- Send a short request plus a code reference to the Claude Code session that is
-- already running in another window/pane of this tmux session, without leaving nvim.
-- The message carries file, line numbers and the code itself, so Claude keeps its
-- context and rarely has to look anything up.
local M = {}

local function tmux(args, stdin)
  local res = vim.system(vim.list_extend({ "tmux" }, args), { stdin = stdin, text = true }):wait()
  return res.code == 0 and res.stdout or nil
end

-- Pane running claude in this tmux session. With several, prefer nvim's own
-- window, then the one started in nvim's cwd.
local function find_pane()
  if not vim.env.TMUX then return nil, "Not inside a tmux session!" end
  local own = vim.env.TMUX_PANE
  local own_window = vim.trim(tmux { "display-message", "-p", "-t", own, "#{window_id}" } or "")
  local fmt = "#{pane_id}\t#{window_id}\t#{pane_current_command}\t#{pane_current_path}"
  local best, best_score
  for line in vim.gsplit(tmux { "list-panes", "-s", "-t", own, "-F", fmt } or "", "\n", { trimempty = true }) do
    local id, window, cmd, dir = unpack(vim.split(line, "\t"))
    if cmd == "claude" and id ~= own then
      local score = (window == own_window and 2 or 0) + (dir == vim.fn.getcwd() and 1 or 0)
      if not best or score > best_score then
        best, best_score = { id = id, dir = dir }, score
      end
    end
  end
  if not best then return nil, "No running claude found in this tmux session" end
  return best
end

-- Claude is showing a menu (permission prompt, question): our Enter would answer it.
local function is_asking(pane)
  return (tmux { "capture-pane", "-p", "-t", pane.id } or ""):find "❯ %d+%. " ~= nil
end

local function send(pane, context, request)
  local pasted = not context
    or tmux({ "load-buffer", "-b", "nvim-claude", "-" }, context .. "\n")
      and tmux { "paste-buffer", "-p", "-r", "-d", "-b", "nvim-claude", "-t", pane.id }
  local ok = pasted
    -- typed, not pasted, so it reads as your own words; the trailing space closes
    -- a completion menu (`@foo`) that would otherwise swallow the Enter
    and tmux { "send-keys", "-t", pane.id, "-l", "--", request .. " " }
  if not ok then return vim.notify("Sending to claude failed", vim.log.levels.ERROR) end
  -- an Enter right behind the text would be taken as a newline of the paste
  vim.defer_fn(function()
    tmux { "send-keys", "-t", pane.id, "Enter" }
    vim.notify "Sent to claude"
  end, 300)
end

-- Reference to the current file, with the current line / visual selection unless
-- whole_file is set. Returns a short label for the prompt and the text to send.
local function reference(pane, name, whole_file)
  local path = vim.fs.relpath(pane.dir, name) or name
  local label, context = vim.fs.basename(name), "File: " .. path
  if not whole_file then
    local mode = vim.fn.mode()
    local from, to, lines = vim.fn.getpos ".", vim.fn.getpos ".", nil
    if mode:match "[vV\22]" then
      from = vim.fn.getpos "v"
      lines = vim.fn.getregion(from, to, { type = mode })
      vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
    else
      lines = { vim.api.nvim_get_current_line() }
    end
    local first, last = math.min(from[2], to[2]), math.max(from[2], to[2])
    local range = first == last and tostring(first) or first .. "-" .. last
    label, context = label .. ":" .. range, context .. ":" .. range
    local code = table.concat(lines, "\n")
    if vim.trim(code) ~= "" then
      local fence = code:find("```", 1, true) and "````" or "```"
      context = context .. "\n" .. fence .. vim.bo.filetype .. "\n" .. code .. "\n" .. fence
    end
  end
  return label, context
end

-- Errors and warnings (LSP and linters) of the current file, in visual mode only
-- those touching the selected lines. Returns nil if there are none.
local MAX_DIAGNOSTICS = 50
local function diagnostics(pane, name)
  local first, last = 1, math.huge
  if vim.fn.mode():match "[vV\22]" then
    first, last = vim.fn.line "v", vim.fn.line "."
    if first > last then first, last = last, first end
    vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
  end
  local found = vim.tbl_filter(function(d)
    return d.lnum + 1 <= last and (d.end_lnum or d.lnum) + 1 >= first
  end, vim.diagnostic.get(0, { severity = { min = vim.diagnostic.severity.WARN } }))
  if #found == 0 then return nil end
  table.sort(found, function(a, b)
    if a.lnum ~= b.lnum then return a.lnum < b.lnum end
    return a.col < b.col
  end)

  local out = { "File: " .. (vim.fs.relpath(pane.dir, name) or name), "Diagnostics (line:col):" }
  for i, d in ipairs(found) do
    if i > MAX_DIAGNOSTICS then
      out[#out + 1] = ("... and %d more"):format(#found - MAX_DIAGNOSTICS)
      break
    end
    local severity = d.severity == vim.diagnostic.severity.ERROR and "error" or "warning"
    -- source and code (e.g. "clangd unused-variable") are what ignore comments need
    local origin = vim.trim((d.source or "") .. " " .. tostring(d.code or ""))
    out[#out + 1] = ("%d:%d %s: %s%s"):format(
      d.lnum + 1,
      d.col + 1,
      severity,
      vim.trim((d.message:gsub("%s*\n%s*", " "))),
      origin ~= "" and " [" .. origin .. "]" or ""
    )
  end
  return ("%s, %d diagnostics"):format(vim.fs.basename(name), #found), table.concat(out, "\n")
end

-- Ready-made requests for M.preset, %s is the filetype. In normal mode only the
-- cursor line is sent, so they say how to find the rest of the block.
local PRESETS = {
  pseudo = "Translate this pseudocode (or code from another language) into valid, idiomatic %s, replacing it in place. "
    .. "If only one line is given, it marks the spot: translate the whole pseudocode block around it. "
    .. "Keep the behavior, reuse the names, helpers and style of the file, and leave everything else unchanged. "
    .. "If something is ambiguous, pick the most likely meaning and tell me.",
  implement = "Implement in %s what this comment/TODO asks for, at that place in the file. "
    .. "If only one line is given, read the whole comment around it. "
    .. "Follow the style of the file and change only what is needed. "
    .. "Afterwards remove the instruction, but keep any part that still documents the code.",
}

-- Prompt for a request and send it to claude; with `request` given, send that
-- right away. scope:
--   "code"   with the current line, or the selection in visual mode
--   "file"   with the path of the current file
--   "diagnostics"   with the errors/warnings of the file, or of the selection
--   "none"   just the request (slash commands like /compact work too)
function M.ask(scope, request)
  local name = vim.api.nvim_buf_get_name(0)
  if scope ~= "none" and (name == "" or vim.bo.buftype ~= "") then
    return vim.notify("Not a file buffer", vim.log.levels.WARN)
  end
  local pane, err = find_pane()
  if not pane then return vim.notify(err, vim.log.levels.ERROR) end

  local label, context = "general", nil
  if scope == "diagnostics" then
    label, context = diagnostics(pane, name)
    if not label then return vim.notify "No errors or warnings here" end
  elseif scope ~= "none" then
    label, context = reference(pane, name, scope == "file")
  end

  local function submit(text)
    if not text or vim.trim(text) == "" then return end
    if is_asking(pane) then
      return vim.notify("Claude is waiting for an answer, nothing sent", vim.log.levels.WARN)
    end
    vim.cmd "silent! wall" -- Claude reads from disk, and unsaved edits would block the auto-reload
    send(pane, context, vim.trim(text))
  end
  if request then return submit(request) end
  vim.ui.input({ prompt = "Claude (" .. label .. "): " }, submit)
end

-- Send the current line / selection with one of the PRESETS, without prompting.
function M.preset(name)
  local filetype = vim.bo.filetype ~= "" and vim.bo.filetype or "the language of this file"
  M.ask("code", PRESETS[name]:format(filetype))
end

return M
