-- Move this nvim (started in a plain kitty window) into a new tmux session.
-- Saves the session (buffers, tabs, splits, cwd), quits, then a detached helper
-- waits for this nvim to exit (so no swap-file clash), closes the old kitty window
-- (by hanging up its shell), and opens kitty + tmux where the shell runs
-- `nvim -S <session>`, so nvim is a normal job of the tmux shell again (ctrl-z / fg).
-- Undo history survives via 'undofile', registers/marks via shada.
local M = {}

local shells = { zsh = true, bash = true, sh = true, fish = true }

local helper = [[
exec </dev/null >/dev/null 2>&1   # nvim's pipes vanish when it quits
nvim_pid=$1 shell_pid=$2 cwd=$3 session=$4
while kill -0 "$nvim_pid" 2>/dev/null; do sleep 0.05; done
[ -n "$shell_pid" ] && kill -HUP "$shell_pid"
unset NVIM NVIM_LISTEN_ADDRESS
s=$(tmux new-session -d -P -F '#{session_name}' -c "$cwd") || exit 1
tmux send-keys -t "$s" "nvim -S $(printf %q "$session")" Enter
exec kitty -e tmux attach -t "$s"
]]

function M.move()
  if vim.env.TMUX then
    return vim.notify("Already inside tmux", vim.log.levels.WARN)
  end

  local unsaved, terms = {}, 0
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[b].buftype == "terminal" then
      terms = terms + 1
    elseif vim.bo[b].modified and vim.bo[b].buflisted then
      table.insert(unsaved, vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ":~:."))
    end
  end
  if #unsaved > 0 then
    return vim.notify("Unsaved buffers, write them first:\n" .. table.concat(unsaved, "\n"), vim.log.levels.WARN)
  end
  if terms > 0 and vim.fn.confirm(terms .. " terminal buffer(s) will be closed. Continue?", "&Yes\n&No", 2) ~= 1 then
    return
  end

  local session = vim.fn.stdpath "state" .. "/to-tmux-session.vim"
  local saved = vim.o.sessionoptions
  vim.o.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize"
  local ok, err = pcall(vim.cmd, "mksession! " .. vim.fn.fnameescape(session))
  vim.o.sessionoptions = saved
  if not ok then
    return vim.notify("mksession failed: " .. err, vim.log.levels.ERROR)
  end

  -- this lua runs in the nvim server, a child of the TUI process (also "nvim"):
  -- wait for the outermost nvim, and only close the old window if a shell started it
  local function comm(pid) return (vim.fn.readfile("/proc/" .. pid .. "/comm")[1] or "") end
  local function parent(pid) return tonumber(vim.fn.readfile("/proc/" .. pid .. "/stat")[1]:match "%) %S+ (%d+)") end
  local nvim_pid = vim.fn.getpid()
  while comm(parent(nvim_pid)) == "nvim" do nvim_pid = parent(nvim_pid) end
  local ppid = parent(nvim_pid)
  local shell_pid = shells[comm(ppid)] and tostring(ppid) or ""

  vim.fn.jobstart({ "bash", "-c", helper, "to-tmux", tostring(nvim_pid), shell_pid, vim.fn.getcwd(), session },
    { detach = true })
  vim.cmd "qa!"
end

return M
