-- Keys for i3/scripts/camera: Space shoots, s shoots a sketch (cleaned up afterwards), 1-9 count down first, r rotates, Esc cancels.
local out = mp.get_opt("camera-out")
local overlay = mp.create_osd_overlay("ass-events")
local measure = mp.create_osd_overlay("ass-events")
measure.compute_bounds, measure.hidden = true, true
local timer, last

-- look: font and sizes (the overlay is 720 units high), colors by palette name
local font = "JetBrainsMono Nerd Font"
local hint_size, count_size = 24, 200
local colors = { bg = "#1F1F28", fg = "#DCD7BA", blue = "#7E9CD8", red = "#E82424" }

-- colors of the active theme, written by themectl
local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
local file = io.open(state .. "/theme/i3-colors.conf")
if file then
    for line in file:lines() do
        local name, hex = line:match("^set%s+%$(%w+)%s+(#%x%x%x%x%x%x)")
        if name then colors[name] = hex end
    end
    file:close()
end

-- "#rrggbb" -> ASS tag (which wants bbggrr)
local function color(name)
    local r, g, b = colors[name]:match("#(%x%x)(%x%x)(%x%x)")
    return "{\\1c&H" .. b .. g .. r .. "&}"
end

-- text on a round pill, like the bars; align: 2 = bottom center, 5 = center
local function show(text, align, size)
    last = { text, align, size }
    local w, h = mp.get_osd_size()
    if not w or w == 0 or h == 0 then return end
    local res_x, res_y = 720 * w / h, 720
    local x, y = res_x / 2, align == 5 and res_y / 2 or res_y - 40
    local body, box
    local function layout()   -- q2: no line wrapping
        body = string.format("{\\an5\\q2\\pos(%f,%f)\\fn%s\\fs%.1f\\b1\\bord0\\shad0}", x, y, font, size) .. text
        measure.res_x, measure.res_y, measure.data = res_x, res_y, body
        box = measure:update()
    end
    layout()
    -- narrow window (upright phone picture): shrink the text until the pill fits
    -- (in steps: the measured box ends at the window edge)
    while box and box.x0 and size > 8 and box.x1 - box.x0 + size * 1.4 > 0.94 * res_x do
        size = size * 0.95
        layout()
    end
    overlay.res_x, overlay.res_y = res_x, res_y
    local pill = ""
    if box and box.x0 then
        -- rectangle with half-circle ends (k: control point distance for an arc)
        local hh = size * 0.75
        local hw = math.max((box.x1 - box.x0) / 2 + size * 0.7, hh)
        local l, r, t, b = x - hw, x + hw, y - hh, y + hh
        local k = hh * 0.4477
        pill = "{\\an7\\pos(0,0)\\bord0\\shad0\\1a&H30&\\p1}" .. color("bg")
            .. string.format("m %d %d l %d %d b %d %d %d %d %d %d b %d %d %d %d %d %d l %d %d b %d %d %d %d %d %d b %d %d %d %d %d %d",
                l + hh, t, r - hh, t,
                r - k, t, r, t + k, r, y,
                r, b - k, r - k, b, r - hh, b,
                l + hh, b,
                l + k, b, l, b - k, l, y,
                l, t + k, l + k, t, l + hh, t)
            .. "{\\p0}\n"
    end
    overlay.data = pill .. body
    overlay:update()
end

local function hint()
    local function key(k, what) return color("blue") .. k .. " " .. color("fg") .. what end
    show(key("space", "photo") .. "   " .. key("s", "sketch") .. "   " .. key("1-9", "countdown") .. "   " .. key("r", "rotate") .. "   " .. key("esc", "close"), 2, hint_size)
end

local function stop()
    if timer then timer:kill() end
    timer = nil
end

local function shoot()
    stop()
    -- "video" = the camera frame itself, without overlay and window scaling
    local ok, err = mp.commandv("screenshot-to-file", out, "video")
    if ok then
        mp.command("quit")
    else
        show(color("red") .. "no picture: " .. tostring(err), 5, hint_size)
    end
end

local function countdown(left)
    stop()
    local function tick()
        if left == 0 then return shoot() end
        show(color("blue") .. left, 5, count_size)
        left = left - 1
    end
    timer = mp.add_periodic_timer(1, tick)
    tick()
end

mp.add_forced_key_binding("SPACE", "shoot", shoot)
mp.add_forced_key_binding("s", "sketch", function()
    -- tells the camera script to run sketch-clean on the picture
    local mark = io.open(out .. ".sketch", "w")
    if mark then mark:close() end
    shoot()
end)
for n = 1, 9 do
    mp.add_forced_key_binding(tostring(n), "countdown" .. n, function() countdown(n) end)
    mp.add_forced_key_binding("KP" .. n, "countdown-kp" .. n, function() countdown(n) end)
end
mp.add_forced_key_binding("r", "rotate", function()
    mp.set_property_number("video-rotate", (mp.get_property_number("video-rotate", 0) + 90) % 360)
end)
mp.add_forced_key_binding("ESC", "cancel", function()
    if timer then stop(); hint() else mp.command("quit") end
end)
mp.register_event("file-loaded", hint)
-- the pill is placed for one window size: redraw when that changes
mp.observe_property("osd-dimensions", "native", function()
    if last then show(unpack(last)) end
end)
