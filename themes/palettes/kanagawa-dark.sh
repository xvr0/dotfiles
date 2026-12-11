# Kanagawa Wave (dark)
# Sourced by ~/.scripts/themectl. Every variable here can be used in
# themes/templates/* as {{name}}.

variant=dark            # dark | light  -> nvim 'background', yazi flavor
nvim_colorscheme=kanagawa
tmux_theme=wave         # tmux-kanagawa (ukiyo) variant: wave | dragon | lotus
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
wallpaper="#1F1F28"
border_focused="#957FB8"

# tmux status line (tmux-kanagawa / ukiyo semantic colors, defaults of "wave")
tmux_text="#dcd7ba"
tmux_bg_bar="#2a2a37"
tmux_bg_pane="#363646"
tmux_highlight="#363646"
tmux_selection="#54546D"
tmux_info="#6a9589"
tmux_accent="#938aa9"
tmux_notice="#dca561"
tmux_error="#e46876"
tmux_muted="#d27e99"
tmux_alert="#ff9e3b"

# i3bar
ws_focused="#7E9CD8"       # focused workspace button (crystalBlue)
ws_focused_text="#16161D"

# GTK apps (file dialogs, ...) and the system dark/light preference (Brave, libadwaita)
gtk_theme=Kanagawa-Purple-Dark
color_scheme=prefer-dark
