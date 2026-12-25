# Kanagawa Lotus (light)
# Sourced by ~/.scripts/themectl. Every variable here can be used in
# themes/templates/* as {{name}}.

variant=light           # dark | light  -> nvim 'background', yazi flavor
nvim_colorscheme=kanagawa
yazi_flavor=kanagawa-lotus

# base
bg="#F2ECBC"            # lotusWhite3
bg_dim="#D5CEA3"        # lotusWhite0  (window borders, i3 background)
fg="#545464"            # lotusInk1
gray="#716E61"          # lotusGray2 (darker than lotusGray3 for contrast)
on_accent="#F2ECBC"     # text drawn on top of an accent color

# accents
red="#E82424"           # lotusRed3
green="#6F894E"         # lotusGreen
yellow="#77713F"        # lotusYellow
blue="#4D699B"          # lotusBlue4
purple="#624C83"        # lotusViolet4
aqua="#5E857A"          # lotusAqua2

# status bar blocks
# bar "chips" (memory, battery): same calm tone as the tmux status bar
surface="#E7DBA0"
surface_fg="#545464"
violet_soft="#E7DBA0"
on_violet_soft="#545464"

# desktop: a color (#rrggbb, rendered as a solid wallpaper) or a path to an image
wallpaper="#DCD5AC"        # lotusWhite1, a bit darker than windows so they stand out
border_focused="#9FB5C9"

# tmux: active pane border, copy-mode selection
tmux_highlight="#766B90"   # active pane border
tmux_selection="#C9CBD1"   # copy-mode selection

# i3bar
ws_focused="#9FB5C9"       # focused workspace button (lotusBlue3)
ws_focused_text="#43436C"

# GTK apps (file dialogs, ...) and the system dark/light preference (Brave, libadwaita)
gtk_theme=Kanagawa-Purple-Light
color_scheme=prefer-light
