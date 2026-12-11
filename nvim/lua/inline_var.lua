-- Inline variable: on a line `name = expr`, replace later uses of `name` with
-- `(expr)` and delete the assignment. Text based, so it works in any language
-- with `name = expr` syntax (python, c/cpp, matlab, lua, ...).
--
-- Handles: optional type prefix (`int a = ...`, `const auto* a = ...`),
-- trailing `;`. Skips `obj.a` / `ptr->a`. Stops at the next reassignment of
-- `name` (its right-hand side is still inlined) or when the indentation drops
-- below the assignment's (end of block/function).
-- Not handled: multi-line expressions, trailing comments, matches inside strings.
local M = {}

-- returns indent, name, rhs if `line` is a simple assignment, else nil
local function parse_assign(line)
  local indent, prefix, name, rhs = line:match "^(%s*)([%w_%s%*&:<>,]-)([%a_][%w_]*)%s*=([^=].*)$"
  if not name then
    return nil
  end
  -- prefix may only be a type (e.g. `int `, `const auto& `), never e.g. `f(`
  if prefix ~= "" and not prefix:match "%s$" and not prefix:match "[%*&]$" then
    return nil
  end
  -- single `:` means a python annotation (`a: int = ...`), not c++ `::`
  if prefix:gsub("::", ""):find(":", 1, true) then
    return nil
  end
  rhs = rhs:gsub("^%s+", ""):gsub("[%s;]+$", "")
  return indent, name, rhs
end

-- replace whole-word `name` with `repl`, skipping member access (`.name`, `->name`)
local function replace_word(s, name, repl)
  local out, i, count = {}, 1, 0
  while true do
    local s0, e0 = s:find("%f[%w_]" .. name .. "%f[^%w_]", i)
    if not s0 then
      break
    end
    out[#out + 1] = s:sub(i, s0 - 1)
    local member = s:sub(s0 - 1, s0 - 1) == "." or s:sub(s0 - 2, s0 - 1) == "->"
    if member then
      out[#out + 1] = name
    else
      out[#out + 1] = repl
      count = count + 1
    end
    i = e0 + 1
  end
  out[#out + 1] = s:sub(i)
  return table.concat(out), count
end

function M.inline()
  local row = vim.api.nvim_win_get_cursor(0)[1] -- 1-based
  local line = vim.api.nvim_get_current_line()
  local indent, name, rhs = parse_assign(line)
  if not name or rhs == "" then
    vim.notify("inline_var: current line is not `name = expr`", vim.log.levels.WARN)
    return
  end

  local repl = "(" .. rhs .. ")"
  local lines = vim.api.nvim_buf_get_lines(0, row, -1, false)
  local total, last = 0, 0

  for i, l in ipairs(lines) do
    local l_indent = l:match "^(%s*)%S"
    if l_indent and #l_indent < #indent then
      break -- left the block
    end
    local _, reassigned = parse_assign(l)
    if reassigned == name then
      -- inline only into the right-hand side, then stop
      local eq = l:find("=", 1, true) -- prefix/name contain no `=`
      local new_rhs, n = replace_word(l:sub(eq + 1), name, repl)
      lines[i] = l:sub(1, eq) .. new_rhs
      total, last = total + n, i
      break
    end
    local new, n = replace_word(l, name, repl)
    lines[i] = new
    total, last = total + n, i
  end

  if total == 0 then
    vim.notify("inline_var: no uses of `" .. name .. "` found", vim.log.levels.WARN)
    return
  end

  -- one undo step: write changed lines, then delete the assignment
  vim.api.nvim_buf_set_lines(0, row, row + last, false, vim.list_slice(lines, 1, last))
  vim.api.nvim_buf_set_lines(0, row - 1, row, false, {})
  vim.notify(("inline_var: inlined `%s` in %d place(s)"):format(name, total))
end

return M
