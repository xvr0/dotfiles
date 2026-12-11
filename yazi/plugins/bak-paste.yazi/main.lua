-- Paste, but on a name conflict rename the *existing* file to <name>.bak
-- (or .bak1, .bak2, ... if that is taken) instead of renaming the new one.

local get_state = ya.sync(function()
	local items = {}
	for _, u in pairs(cx.yanked) do
		items[#items + 1] = tostring(u.url)
	end
	return tostring(cx.active.current.cwd), items
end)

local function free_bak(dst)
	local base = tostring(dst) .. ".bak"
	local bak, i = Url(base), 1
	while fs.cha(bak) do
		bak, i = Url(base .. i), i + 1
	end
	return bak
end

return {
	entry = function(_, job)
		local cwd, items = get_state()
		for _, s in ipairs(items) do
			local src = Url(s)
			-- pasting into the source's own dir: the "old" file IS the source, keep default behaviour
			if tostring(src.parent) ~= cwd then
				local dst = Url(cwd):join(src.name)
				if fs.cha(dst) then
					local ok, err = fs.rename(dst, free_bak(dst))
					if not ok then
						ya.notify { title = "bak-paste", content = tostring(err), level = "error", timeout = 5 }
						return
					end
				end
			end
		end
		ya.emit("paste", job.args or {})
	end,
}
