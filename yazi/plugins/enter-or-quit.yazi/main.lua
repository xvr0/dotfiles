--- @sync entry
-- Enter: on a directory, enter it and quit, so the shell's `y` wrapper cd's there;
-- on a file, open it as usual (nvim etc.). l / right arrow still browse into directories.
return {
	entry = function()
		local h = cx.active.current.hovered
		if h and h.cha.is_dir then
			ya.emit("enter", {})
			ya.emit("quit", {})
		else
			ya.emit("open", {})
		end
	end,
}
