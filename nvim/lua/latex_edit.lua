-- vimtex-style editing for LaTeX on top of the treesitter parser:
-- environment / math / command surroundings, text objects, bold/italic toggles.
local M = {}

local api = vim.api

local function text(node) return vim.treesitter.get_node_text(node, 0) end

local function is_env(node) return node:type():match "_environment$" and node:field("begin")[1] ~= nil end
local function is_math(node)
  local t = node:type()
  return t == "inline_formula" or t == "displayed_equation" or t == "math_environment"
end
local function is_cmd(node) return node:type() == "generic_command" end

-- innermost node around the cursor matching `pred`
local function find(pred)
  vim.treesitter.get_parser(0, "latex"):parse()
  local node = vim.treesitter.get_node { ignore_injections = true }
  while node and not pred(node) do
    node = node:parent()
  end
  return node
end

local function set_text(sr, sc, er, ec, lines) api.nvim_buf_set_text(0, sr, sc, er, ec, lines) end

-- delete a node; if nothing else is on its line(s), the whole line(s) go
local function delete_node(node)
  local sr, sc, er, ec = node:range()
  local first, last = api.nvim_buf_get_lines(0, sr, sr + 1, false)[1], api.nvim_buf_get_lines(0, er, er + 1, false)[1]
  if first:sub(1, sc):match "^%s*$" and last:sub(ec + 1):match "^%s*$" then
    api.nvim_buf_set_lines(0, sr, er + 1, false, {})
  else
    set_text(sr, sc, er, ec, { "" })
  end
end

local function env_name_node(env, side) return env:field(side)[1]:field("name")[1]:field("text")[1] end
local function env_name(env) return text(env_name_node(env, "begin")) end

-- delimiter widths of $..$, \(..\), \[..\], $$..$$
local function delims(node)
  local s = text(node)
  local w = (s:sub(1, 2) == "\\(" or s:sub(1, 2) == "\\[" or s:sub(1, 2) == "$$") and 2 or 1
  return s:sub(1, w), w
end

-- replace the delimiters of an inline/display formula (end first so positions stay valid)
local function swap_delims(node, open, close)
  local sr, sc, er, ec = node:range()
  local _, w = delims(node)
  set_text(er, ec - w, er, ec, { close })
  set_text(sr, sc, sr, sc + w, { open })
end

local function rename_env(env, name)
  local e, b = env_name_node(env, "end"), env_name_node(env, "begin")
  local r = { e:range() }
  set_text(r[1], r[2], r[3], r[4], { name })
  r = { b:range() }
  set_text(r[1], r[2], r[3], r[4], { name })
end

local function warn(msg) vim.notify(msg, vim.log.levels.WARN) end

-- Is the text just before the cursor math? For the snippets (snips/tex.lua).
-- Uses the built-in syntax, not treesitter: it copes with a formula that is still
-- being typed (no closing $ yet). \text{..} inside math counts as text.
function M.in_math()
  local row, col = unpack(api.nvim_win_get_cursor(0))
  local stack = vim.fn.synstack(row, math.max(col, 1))
  for k = #stack, 1, -1 do
    local name = vim.fn.synIDattr(stack[k], "name")
    if name:match "^texMathText" or name:match "^texComment" then return false end
    if name:match "^texMathZone" then return true end
  end
  return false
end

---------------------------------------------------------------- environments

-- dse: delete the surrounding \begin{..} / \end{..} (or \[ \]), keep the content
function M.delete_env()
  local env = find(function(n) return is_env(n) or n:type() == "displayed_equation" end)
  if not env then return warn "no environment here" end
  if is_env(env) then
    delete_node(env:field("end")[1])
    delete_node(env:field("begin")[1])
  else
    local sr, sc, er, ec = env:range()
    set_text(er, ec - 2, er, ec, { "" })
    set_text(sr, sc, sr, sc + 2, { "" })
  end
end

-- cse: rename the surrounding environment (\[ \] becomes a named one)
function M.change_env()
  local env = find(function(n) return is_env(n) or n:type() == "displayed_equation" end)
  if not env then return warn "no environment here" end
  local old = is_env(env) and env_name(env) or ""
  vim.ui.input({ prompt = "Environment: ", default = old }, function(name)
    if not name or name == "" or name == old then return end
    if is_env(env) then
      rename_env(env, name)
    else
      swap_delims(env, "\\begin{" .. name .. "}", "\\end{" .. name .. "}")
    end
  end)
end

-- tse: toggle the star, equation <-> equation*
function M.toggle_star()
  local env = find(is_env)
  if not env then return warn "no environment here" end
  local name = env_name(env)
  rename_env(env, name:sub(-1) == "*" and name:sub(1, -2) or name .. "*")
end

-- ts$: cycle math like vimtex:  $..$ / \(..\)  ->  \[..\]  ->  equation  ->  $..$
function M.toggle_math()
  local node = find(is_math)
  if not node then return warn "not in math" end
  local t = node:type()
  if t == "inline_formula" then
    swap_delims(node, "\\[", "\\]")
  elseif t == "displayed_equation" then
    swap_delims(node, "\\begin{equation}", "\\end{equation}")
  else -- environment -> inline, content joined on one line
    local _, _, br, bc = node:field("begin")[1]:range()
    local er, ec = node:field("end")[1]:range()
    local body = api.nvim_buf_get_text(0, br, bc, er, ec, {})
    local parts = vim.tbl_filter(function(l) return l ~= "" end, vim.tbl_map(vim.trim, body))
    local sr, sc, nr, nc = node:range()
    set_text(sr, sc, nr, nc, { "$" .. table.concat(parts, " ") .. "$" })
  end
end

-- ds$: remove the math delimiters / math environment
function M.delete_math()
  local node = find(is_math)
  if not node then return warn "not in math" end
  if node:type() == "math_environment" then
    delete_node(node:field("end")[1])
    delete_node(node:field("begin")[1])
  else
    swap_delims(node, "", "")
  end
end

---------------------------------------------------------------- commands

local function cmd_arg(cmd)
  for child in cmd:iter_children() do
    if child:type() == "curly_group" then return child end
  end
end

-- dsc: \textbf{word} -> word
function M.delete_cmd()
  local cmd = find(is_cmd)
  if not cmd then return warn "no command here" end
  local arg = cmd_arg(cmd)
  local inner = arg and text(arg):sub(2, -2) or ""
  local sr, sc, er, ec = cmd:range()
  set_text(sr, sc, er, ec, vim.split(inner, "\n"))
end

-- csc: \textbf{word} -> \emph{word}
function M.change_cmd()
  local cmd = find(is_cmd)
  if not cmd then return warn "no command here" end
  local name = cmd:field("command")[1]
  vim.ui.input({ prompt = "Command: \\", default = text(name):sub(2) }, function(new)
    if not new or new == "" then return end
    local sr, sc, er, ec = name:range()
    set_text(sr, sc, er, ec, { "\\" .. new:gsub("^\\", "") })
  end)
end

-- does the document load `pkg`, in the root file or a local .sty/.tex it loads?
local function uses_package(pkg)
  local root = require("latex_watch").root(0)
  local dir = vim.fs.dirname(root)
  local function read(path)
    local ok, lines = pcall(vim.fn.readfile, path)
    return ok and table.concat(vim.tbl_map(function(l) return (l:gsub("^%s*%%.*", "")) end, lines), "\n") or ""
  end
  local function loads(src, on_name)
    for _, pat in ipairs { "\\usepackage%s*(%b{})", "\\usepackage%s*%b[]%s*(%b{})", "\\RequirePackage%s*(%b{})",
      "\\RequirePackage%s*%b[]%s*(%b{})", "\\input%s*(%b{})" } do
      for names in src:gmatch(pat) do
        for name in names:sub(2, -2):gmatch "[^,%s]+" do
          if on_name(name) then return true end
        end
      end
    end
    return false
  end
  return loads(read(root), function(name)
    if name == pkg then return true end
    for _, ext in ipairs { "", ".sty", ".tex" } do
      local path = dir .. "/" .. name .. ext
      if vim.fn.filereadable(path) == 1 and loads(read(path), function(n) return n == pkg end) then return true end
    end
  end)
end

-- \mathbf only works for letters: bold for \alpha, α, \nabla ... in this document
local function bold_symbol_cmd()
  if uses_package "unicode-math" then return "\\symbf" end
  return uses_package "bm" and "\\bm" or "\\boldsymbol" -- \boldsymbol: amsmath
end

-- columns [from, to) of the \command under the cursor including its arguments, or nil
local function command_at(line, col)
  local from, to
  local init = 1
  while true do
    local s, e = line:find("\\%a+", init)
    if not s or s > col + 1 then return end
    -- skip the second half of a line break: \\alpha is \\ followed by "alpha"
    if #line:sub(1, s - 1):match "\\*$" % 2 == 0 and col + 1 <= e then
      from, to = s - 1, e
      break
    end
    init = e + 1
  end
  while true do
    local _, e = line:find("^%b{}", to + 1)
    if not e then _, e = line:find("^%b[]%f[{]", to + 1) end
    if not e then return from, to end
    to = e
  end
end

local bold_math = { ["\\symbf"] = true, ["\\bm"] = true, ["\\boldsymbol"] = true }
local unwrappable = { ["\\begin"] = true, ["\\end"] = true, ["\\left"] = true, ["\\right"] = true }

-- toggle a style command: unwrap the surrounding one, else wrap the word under
-- the cursor (normal mode) or the selection (visual). In math the math variant
-- is used, e.g. \textbf -> \mathbf, or \symbf / \bm for symbols like \alpha.
function M.toggle_style(textcmd, mathcmd)
  return function()
    local visual = vim.fn.mode():match "[vV]"
    local in_math = find(is_math) ~= nil
    local wanted = in_math and mathcmd or textcmd

    if not visual then
      local cmd = find(function(n)
        if not is_cmd(n) then return false end
        local name = text(n:field("command")[1])
        return name == textcmd or name == mathcmd or (mathcmd == "\\mathbf" and bold_math[name])
      end)
      if cmd then
        local arg = cmd_arg(cmd)
        local sr, sc, er, ec = cmd:range()
        set_text(sr, sc, er, ec, vim.split(arg and text(arg):sub(2, -2) or "", "\n"))
        return
      end
    end

    local sr, sc, er, ec
    if visual then
      vim.cmd "normal! \27"
      local s, e = api.nvim_buf_get_mark(0, "<"), api.nvim_buf_get_mark(0, ">")
      local last = api.nvim_buf_get_lines(0, e[1] - 1, e[1], false)[1]
      sr, sc, er = s[1] - 1, s[2], e[1] - 1
      if visual == "V" then
        sc, ec = 0, #last
      else
        ec = math.min(e[2], #last - 1)
        ec = ec + vim.str_utf_end(last, ec + 1) + 1
      end
    else
      -- the \command under the cursor, else the word (letters, digits, non-ASCII like ä or α)
      local row, col = unpack(api.nvim_win_get_cursor(0))
      local line = api.nvim_get_current_line()
      sr, er = row - 1, row - 1
      sc, ec = command_at(line, col)
      if not sc then
        local before = line:sub(1, col):match "[%w\128-\255]*$"
        local after = line:sub(col + 1):match "^[%w\128-\255]*"
        if after == "" then return warn "no word under cursor" end
        sc, ec = col - #before, col + #after
      elseif unwrappable[line:sub(sc + 1, ec):match "^\\%a+"] then
        return warn "can't wrap this command"
      end
    end
    if wanted == "\\mathbf" then
      local target = table.concat(api.nvim_buf_get_text(0, sr, sc, er, ec, {}), "\n")
      if target:find "[\\\128-\255]" then wanted = bold_symbol_cmd() end
    end
    set_text(er, ec, er, ec, { "}" })
    set_text(sr, sc, sr, sc, { wanted .. "{" })
  end
end

---------------------------------------------------------------- text objects

-- select [sr,sc]..[er,ec] (0-based, end exclusive) in visual mode
local function select(sr, sc, er, ec, linewise)
  if vim.fn.mode():match "[vV\22]" then vim.cmd "normal! \27" end
  if ec == 0 and er > sr then -- ends at the start of a line: stop at the line before
    er = er - 1
    ec = #api.nvim_buf_get_lines(0, er, er + 1, false)[1]
  end
  api.nvim_win_set_cursor(0, { sr + 1, sc })
  vim.cmd("normal! " .. (linewise and "V" or "v"))
  api.nvim_win_set_cursor(0, { er + 1, math.max(ec - 1, 0) })
end

-- inner part between two nodes / positions: whole lines if the delimiters sit
-- on their own lines, else the characters between them
local function select_inner(br, bc, er, ec)
  local bline = api.nvim_buf_get_lines(0, br, br + 1, false)[1]
  local eline = api.nvim_buf_get_lines(0, er, er + 1, false)[1]
  if er > br + 1 and bline:sub(bc + 1):match "^%s*$" and eline:sub(1, ec):match "^%s*$" then
    select(br + 1, 0, er - 1, #api.nvim_buf_get_lines(0, er - 1, er, false)[1], true)
  else
    select(br, bc, er, ec)
  end
end

-- whole node; linewise if it has its lines to itself
local function select_around(node)
  local sr, sc, er, ec = node:range()
  local first = api.nvim_buf_get_lines(0, sr, sr + 1, false)[1]
  local last = api.nvim_buf_get_lines(0, er, er + 1, false)[1]
  select(sr, sc, er, ec, first:sub(1, sc):match "^%s*$" and last:sub(ec + 1):match "^%s*$")
end

function M.textobj_env(inner)
  return function()
    local env = find(is_env)
    if not env then return end
    if inner then
      local _, _, br, bc = env:field("begin")[1]:range()
      local er, ec = env:field("end")[1]:range()
      select_inner(br, bc, er, ec)
    else
      select_around(env)
    end
  end
end

function M.textobj_math(inner)
  return function()
    local node = find(is_math)
    if not node then return end
    local sr, sc, er, ec = node:range()
    if not inner then return select_around(node) end
    if node:type() == "math_environment" then
      local _, _, br, bc = node:field("begin")[1]:range()
      local nr, nc = node:field("end")[1]:range()
      select_inner(br, bc, nr, nc)
    else
      local _, w = delims(node)
      select_inner(sr, sc + w, er, ec - w)
    end
  end
end

---------------------------------------------------------------- setup

function M.setup(buf)
  local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc, silent = true }) end

  map("n", "dse", M.delete_env, "LaTeX: delete surrounding environment")
  map("n", "cse", M.change_env, "LaTeX: change surrounding environment")
  map("n", "tse", M.toggle_star, "LaTeX: toggle environment star")
  map("n", "ts$", M.toggle_math, "LaTeX: cycle $..$ -> \\[..\\] -> equation")
  map("n", "ds$", M.delete_math, "LaTeX: delete surrounding math")
  map("n", "dsc", M.delete_cmd, "LaTeX: delete surrounding command")
  map("n", "csc", M.change_cmd, "LaTeX: change surrounding command")
  map({ "n", "x" }, "<localleader>b", M.toggle_style("\\textbf", "\\mathbf"), "LaTeX: toggle bold")
  map({ "n", "x" }, "<localleader>i", M.toggle_style("\\textit", "\\mathit"), "LaTeX: toggle italic")
  map({ "n", "x" }, "<localleader>e", M.toggle_style("\\emph", "\\mathrm"), "LaTeX: toggle emph")

  map({ "x", "o" }, "ie", M.textobj_env(true), "LaTeX: inner environment")
  map({ "x", "o" }, "ae", M.textobj_env(false), "LaTeX: around environment")
  map({ "x", "o" }, "i$", M.textobj_math(true), "LaTeX: inner math")
  map({ "x", "o" }, "a$", M.textobj_math(false), "LaTeX: around math")

  local sec = [[\v^\s*\\(part|chapter|(sub)*section|paragraph)\*?\{]]
  map({ "n", "x", "o" }, "]]", function() vim.fn.search(sec, "W") end, "LaTeX: next section")
  map({ "n", "x", "o" }, "[[", function() vim.fn.search(sec, "bW") end, "LaTeX: previous section")

  local watch = require "latex_watch"
  map("n", "<localleader>ll", watch.toggle, "LaTeX: start/stop continuous compile")
  map("n", "<localleader>lv", watch.view, "LaTeX: forward search in zathura")
  map("n", "<localleader>lc", watch.clean, "LaTeX: clean aux files")
  map("n", "<localleader>le", function() vim.diagnostic.setloclist { title = "LaTeX errors" } end, "LaTeX: errors")
  map("n", "<localleader>lt", vim.lsp.buf.document_symbol, "LaTeX: table of contents")

  -- nvim-surround: ys{motion}e asks for an environment, ys{motion}c for a command
  local ok, surround = pcall(require, "nvim-surround")
  if ok then
    local input = require("nvim-surround.config").get_input
    surround.buffer_setup {
      surrounds = {
        e = { add = function()
          local env = input "Environment: "
          if env then return { { "\\begin{" .. env .. "}" }, { "\\end{" .. env .. "}" } } end
        end },
        c = { add = function()
          local cmd = input "Command: \\"
          if cmd then return { { "\\" .. cmd .. "{" }, { "}" } } end
        end },
        ["$"] = { add = { "$", "$" } },
      },
    }
  end
end

return M
