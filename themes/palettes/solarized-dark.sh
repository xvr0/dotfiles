# Solarized Dark  (https://ethanschoonover.com/solarized/)
# base03 #002b36  base02 #073642  base01 #586e75  base00 #657b83
# base0  #839496  base1  #93a1a1  base2  #eee8d5  base3  #fdf6e3
# yellow #b58900  orange #cb4b16  red #dc322f  magenta #d33682
# violet #6c71c4  blue   #268bd2  cyan #2aa198 green  #859900

variant=dark
nvim_colorscheme=solarized
tmux_theme=solarized/dark
yazi_flavor=solarized-dark

# base
bg="#002B36"            # base03
bg_dim="#00212B"        # a shade darker than base03 (window borders)
fg="#839496"            # base0
gray="#586E75"          # base01
on_accent="#FDF6E3"

# accents
red="#DC322F"
green="#859900"
yellow="#B58900"
blue="#268BD2"
purple="#6C71C4"        # violet
aqua="#2AA198"          # cyan

# status bar blocks
# bar "chips" (memory, battery): same calm tone as the tmux status bar
surface="#073642"
surface_fg="#93A1A1"
violet_soft="#073642"
on_violet_soft="#93A1A1"

wallpaper="#002B36"
border_focused="#268BD2"

# i3bar
ws_focused="#268BD2"
ws_focused_text="#FDF6E3"

# tmux status line
tmux_text="#93A1A1"
tmux_bg_bar="#073642"
tmux_bg_pane="#002B36"
tmux_highlight="#586E75"
tmux_selection="#002B36"
tmux_info="#268BD2"
tmux_accent="#268BD2"
tmux_notice="#B58900"
tmux_error="#DC322F"
tmux_muted="#2AA198"
tmux_alert="#D33682"

# GTK apps (file dialogs, ...) and the system dark/light preference (Brave, libadwaita)
gtk_theme=Adwaita-dark
color_scheme=prefer-dark
