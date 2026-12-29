-- Translate pseudocode (or code from another language) in place into the language
-- of the file: one bare `claude -p` call without tools, agent or session. Runs on
-- the claude.ai login, so it counts against the plan limits. Undo with u.
local M = {}

local MODEL = "sonnet"
local CONTEXT = 30 -- lines sent above and below, for names and style
local TIMEOUT = 60000

local SYSTEM = "Translate the text in <translate> (pseudocode or code from another language) into valid, idiomatic "
  .. "code of the given filetype. <before> and <after> are the surrounding code, only for names and style. "
  .. "Translate only what is there, add nothing. Output only the replacement code: no fences, no explanation."

local ns = vim.api.nvim_create_namespace "claude_translate"

local function min_indent(lines)
  local indent
  for _, line in ipairs(lines) do
    local lead = line:match "^(%s*)%S"
    if lead and (not indent or #lead < #indent) then indent = lead end
  end
  return indent or ""
end

-- Answer as lines, without fences, indented like the original
local function clean(answer, original)
  local lines = vim.split(answer:gsub("\r", ""), "\n")
  local function trim()
    while lines[1] and not lines[1]:find "%S" do table.remove(lines, 1) end
    while lines[#lines] and not lines[#lines]:find "%S" do table.remove(lines) end
  end
  trim()
  if #lines >= 2 and lines[1]:match "^%s*```" and lines[#lines]:match "^%s*```%s*$" then
    table.remove(lines)
    table.remove(lines, 1)
    trim()
  end
  local old, new = #min_indent(lines), min_indent(original)
  return vim.tbl_map(function(line) return line:find "%S" and new .. line:sub(old + 1) or "" end, lines)
end

-- Current line, or the selected lines (always whole lines)
function M.run()
  local buf = vim.api.nvim_get_current_buf()
  if not vim.bo[buf].modifiable then return vim.notify("Buffer is not modifiable", vim.log.levels.WARN) end
  local first, last = vim.fn.line ".", vim.fn.line "."
  if vim.fn.mode():match "[vV\22]" then
    first = vim.fn.line "v"
    if first > last then first, last = last, first end
    vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
  end
  local function get(from, to) return vim.api.nvim_buf_get_lines(buf, math.max(from, 0), to, false) end
  local original = get(first - 1, last)
  local source = table.concat(original, "\n")
  if vim.trim(source) == "" then return vim.notify "Nothing to translate here" end

  local input = ("Filetype: %s\n<before>\n%s\n</before>\n<translate>\n%s\n</translate>\n<after>\n%s\n</after>\n"):format(
    vim.bo[buf].filetype ~= "" and vim.bo[buf].filetype or vim.fs.basename(vim.api.nvim_buf_get_name(buf)),
    table.concat(get(first - 1 - CONTEXT, first - 1), "\n"),
    source,
    table.concat(get(last, last + CONTEXT), "\n")
  )

  -- follows the lines while you keep editing elsewhere
  local mark = vim.api.nvim_buf_set_extmark(buf, ns, first - 1, 0, {
    end_row = last - 1,
    end_col = #original[#original],
    virt_text = { { " translating…", "Comment" } },
  })

  local function done(res)
    if not vim.api.nvim_buf_is_valid(buf) then return end
    local pos = vim.api.nvim_buf_get_extmark_by_id(buf, ns, mark, { details = true })
    vim.api.nvim_buf_del_extmark(buf, ns, mark)
    if res.code ~= 0 or vim.trim(res.stdout or "") == "" then
      local reason = vim.trim((res.stderr or "") .. " " .. (res.stdout or ""))
      if res.code == 124 then reason = "timed out" end
      return vim.notify("Translation failed: " .. reason, vim.log.levels.ERROR)
    end
    local from, to = pos[1], pos[3] and pos[3].end_row + 1
    if not from or not vim.deep_equal(get(from, to), original) then
      return vim.notify("Lines changed meanwhile, translation dropped", vim.log.levels.WARN)
    end
    vim.api.nvim_buf_set_lines(buf, from, to, false, clean(res.stdout, original))
  end

  -- stylua: ignore
  local cmd = {
    -- an API key would be billed instead of the plan
    "env", "-u", "ANTHROPIC_API_KEY", "-u", "ANTHROPIC_AUTH_TOKEN",
    "claude", "-p", "--model", MODEL, "--tools", "", "--strict-mcp-config", "--setting-sources", "",
    "--no-session-persistence", "--system-prompt", SYSTEM,
  }
  -- neutral cwd, so no project instructions are picked up
  vim.system(cmd, { stdin = input, text = true, timeout = TIMEOUT, cwd = vim.fn.stdpath "cache" }, vim.schedule_wrap(done))
end

return M
