#!/usr/bin/env bash
# link.sh - symlink everything in this repo to where the programs look for it
#
#   ./link.sh           create missing links, copy missing seed files
#   ./link.sh --check   only report what is missing or different (changes nothing)
#
# Safe to run repeatedly. Anything in the way is moved to
# ~/.dotfiles-backup/<timestamp>/, never deleted. New config: add a line below.

set -euo pipefail

DOT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
CHECK=0; [[ ${1:-} == --check ]] && CHECK=1
bad=0

# themectl and the i3/shell configs use ~/dotfiles literally
[[ $DOT == "$HOME/dotfiles" ]] || { echo "this repo has to live in ~/dotfiles (is: $DOT)" >&2; exit 1; }

# <path in repo>  <path relative to ~>
LINKS="
.bashrc                         .bashrc
.bash_profile                   .bash_profile
.zshrc                          .zshrc
.tmux.conf                      .tmux.conf
.scripts                        .scripts
.scripts/clean.sh               clean.sh
home/xinitrc                    .xinitrc
home/clang-format               .clang-format
home/condarc                    .condarc
home/chat-CLAUDE.md             chat/CLAUDE.md
i3                              .config/i3
picom                           .config/picom
dunst                           .config/dunst
kitty                           .config/kitty
nvim                            .config/nvim
nvim-tmux                       .config/nvim-tmux
spotify-player                  .config/spotify-player
yazi                            .config/yazi
zathura                         .config/zathura
applications/mimeapps.list      .config/mimeapps.list
applications/nvim-kitty.desktop .local/share/applications/nvim-kitty.desktop
applications/spotify-player.desktop .local/share/applications/spotify-player.desktop
bin/hdmi                        bin/hdmi
bin/usbmount                    bin/usbmount
bin/osic                        bin/osic
bin/snow                        bin/snow
bin/chat                        bin/chat
bin/texnote                     bin/texnote
bin/mailme                      bin/mailme
bin/sshtmux                     bin/sshtmux
"

# Copied once, not linked: themectl rewrites the GTK files on every theme switch,
# and the DPI in .Xresources is different on every machine.
SEEDS="
seed/gtk-3.0/settings.ini       .config/gtk-3.0/settings.ini
seed/gtk-4.0/settings.ini       .config/gtk-4.0/settings.ini
seed/gtkrc-2.0                  .gtkrc-2.0
seed/Xresources                 .Xresources
"

while read -r src dst; do
    [[ -n $src ]] || continue
    target="$DOT/$src" link="$HOME/$dst"
    [[ -e $target ]] || { echo "MISSING IN REPO  $src"; bad=1; continue; }
    [[ -L $link && $(readlink -f "$link") == "$target" ]] && continue
    if (( CHECK )); then
        bad=1
        if [[ -e $link || -L $link ]]; then echo "NOT LINKED  ~/$dst (something else is there)"
        else echo "NOT LINKED  ~/$dst (missing)"; fi
        continue
    fi
    if [[ -e $link || -L $link ]]; then
        mkdir -p "$BACKUP/$(dirname "$dst")"
        mv "$link" "$BACKUP/$dst"
        echo "backup  ~/$dst -> $BACKUP/$dst"
    fi
    mkdir -p "$(dirname "$link")"
    ln -s "$target" "$link"
    echo "link    ~/$dst -> $target"
done <<<"$LINKS"

while read -r src dst; do
    [[ -n $src ]] || continue
    [[ -e $HOME/$dst ]] && continue
    # the seed has the DPI of the laptop panel
    [[ $dst == .Xresources ]] && ! compgen -G "/sys/class/drm/card*-eDP-*" >/dev/null && continue
    if (( CHECK )); then echo "NO SEED     ~/$dst"; bad=1; continue; fi
    mkdir -p "$(dirname "$HOME/$dst")"
    cp "$DOT/$src" "$HOME/$dst"
    echo "seed    ~/$dst"
done <<<"$SEEDS"

(( bad )) || echo "ok: everything in place"
exit "$bad"
