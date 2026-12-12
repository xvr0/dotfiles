#!/usr/bin/env bash
# eda-tmux.sh - tmux workspace for IIC-OSIC-TOOLS
#   window 1 "nvim"  : nvim in ~/eda/designs (host)
#   window 2 "shell" : host shell in ~/eda/designs
#   window 3 "eda"   : shell inside the X11 container (GUI apps open on your i3 desktop)
# Run it again to re-attach to the existing session.

SESSION="eda"
DIR="$HOME/eda/designs"
CONTAINER="iic-osic-tools_xserver_uid_$(id -u)"
CONTAINER_DIR="/foss/designs"

# Attach (or switch, if already inside tmux) to an existing session
attach() {
  if [ -n "$TMUX" ]; then
    tmux switch-client -t "$SESSION"
  else
    tmux attach-session -t "$SESSION"
  fi
}

if tmux has-session -t "$SESSION" 2>/dev/null; then
  attach
  exit 0
fi

# Window 1: nvim (started via send-keys so quitting nvim leaves a shell instead of closing the window)
tmux new-session -d -s "$SESSION" -n nvim -c "$DIR"
tmux send-keys -t "$SESSION:nvim" "nvim ." C-m

# Window 2: plain host shell
tmux new-window -t "$SESSION" -n shell -c "$DIR"

# Window 3: shell inside the container
tmux new-window -t "$SESSION" -n eda -c "$DIR"
if docker container inspect "$CONTAINER" >/dev/null 2>&1; then
  docker start "$CONTAINER" >/dev/null
  tmux send-keys -t "$SESSION:eda" \
    "docker exec -it -w $CONTAINER_DIR $CONTAINER bash" C-m
else
  tmux send-keys -t "$SESSION:eda" \
    "echo 'Container $CONTAINER not found - run ./start_x.sh in your IIC-OSIC-TOOLS folder first.'" C-m
fi

# Start on the nvim window
tmux select-window -t "$SESSION:nvim"
attach
