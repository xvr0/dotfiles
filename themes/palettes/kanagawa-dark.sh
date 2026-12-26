# Kanagawa Wave (dark)
# Sourced by ~/.scripts/themectl. Every variable here can be used in
# themes/templates/* as {{name}}.

variant=dark            # dark | light  -> nvim 'background', yazi flavor
nvim_colorscheme=kanagawa
yazi_flavor=kanagawa

# base
bg="#1F1F28"            # sumiInk3
bg_dim="#16161D"        # sumiInk0  (window borders, i3 background)
fg="#DCD7BA"            # fujiWhite
gray="#727169"          # fujiGray
on_accent="#16161D"     # text drawn on top of an accent color

# accents
red="#E82424"           # samuraiRed
green="#98BB6C"         # springGreen
yellow="#E6C384"        # carpYellow
blue="#7E9CD8"          # crystalBlue
purple="#957FB8"        # oniViolet
aqua="#7AA89F"          # waveAqua2

# status bar blocks
# bar "chips" (memory, battery): same calm tone as the tmux status bar
surface="#2A2A37"
surface_fg="#DCD7BA"
violet_soft="#2A2A37"
on_violet_soft="#DCD7BA"

# desktop: a color (#rrggbb, rendered as a solid wallpaper) or a path to an image
wallpaper="$THEMES_DIR/testwallpaper.jpg"   # plain: "#1F1F28"
opacity=0.85            # terminal background (kitty and all in it) and notifications, 1.0 = solid; picom blurs behind it
bar_gray="#A6A69C"      # dim bar text, lighter than gray to be readable on the wallpaper
border_focused="#957FB8"

# tmux: active pane border, copy-mode selection
tmux_highlight="#363646"
tmux_selection="#54546D"

# i3bar
ws_focused="#7E9CD8"       # focused workspace button (crystalBlue)
ws_focused_text="#16161D"

# GTK apps (file dialogs, ...) and the system dark/light preference (Brave, libadwaita)
gtk_theme=Kanagawa-Purple-Dark
color_scheme=prefer-dark
