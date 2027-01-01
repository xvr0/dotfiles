# bash port of .zshrc; ble.sh gives the zsh-autosuggestions / syntax-highlighting feel

[[ $- != *i* ]] && return   # non-interactive: nothing to do

# ble.sh: loaded first, attached at the very end (its documented order)
[[ -f ~/.local/share/blesh/ble.sh ]] && source ~/.local/share/blesh/ble.sh --noattach

###############
# environment #
###############

export EDITOR=nvim

# colorscheme of the whole setup, switch with `themectl <name>` / `themectl toggle`
export THEME="$(cat ~/.local/state/theme/current 2>/dev/null || echo kanagawa-dark)"

# IHP PDK
export PDK_ROOT="$HOME/pdks/IHP-Open-PDK"
export PDK="ihp-sg13g2"

export ELITBOARDDIR="$HOME/nes/arm/toolchain/bin"

###############
# PATH        #
###############

# rebuilt from scratch, like the zsh path=( ... ): no duplicates in nested shells
PATH=
for d in \
  /usr/local/texlive/2024/bin/x86_64-linux \
  /sbin /bin /usr/local/sbin /usr/local/bin /usr/bin /usr/sbin \
  /usr/bin/site_perl /usr/bin/vendor_perl /usr/bin/core_perl \
  "$HOME/.cargo/bin" \
  "$HOME/.scripts" \
  "$ELITBOARDDIR" \
  "$HOME/intelFPGA/20.1/modelsim_ase/bin" \
  "$HOME/intelFPGA_lite/20.1/modelsim_ase/bin" \
  "$HOME/intelFPGA_lite/20.1/quartus/bin"
do
  [[ -d $d ]] && PATH="${PATH:+$PATH:}$d"
done

# juliaup
PATH="$HOME/.juliaup/bin:$PATH"
export PATH

if [[ -d $HOME/miniconda3 ]]; then   # laptop; the PC uses micromamba (below)
# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$("$HOME/miniconda3/bin/conda" 'shell.bash' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]; then
        . "$HOME/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="$HOME/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<
fi

# micromamba (PC)
if [[ -x $HOME/bin/micromamba ]]; then
    export MAMBA_EXE="$HOME/bin/micromamba"
    export MAMBA_ROOT_PREFIX="$HOME/.local/share/mamba"
    eval "$("$MAMBA_EXE" shell hook --shell bash --root-prefix "$MAMBA_ROOT_PREFIX" 2>/dev/null)"
    alias mm="micromamba"
    alias mma="micromamba activate"
fi

# after conda so these take precedence over its python etc.
# the PC's riscv directory has a date suffix, hence the glob
for d in "$HOME/.local/bin" "$HOME/bin" /opt/riscv-gnu-toolchain-multi*/bin; do
  [[ -d $d ]] && PATH="$d:$PATH"
done

export PATH="$HOME/riscv/bin:$PATH"
export PATH="$HOME/lvas/ModernSystemDesign/riscv-tiny-rv32i/isa/build/lib:$PATH"
export PATH="$HOME/lvas/ModernSystemDesign/riscv-vp-plusplus/vp/build/bin:$PATH"

export GOWIN_PACK=~/apicula-tlvds/gowin_pack
export OSS_CAD=~/oss-cad-suite

###############
# shell       #
###############

HISTFILE=~/.bash_history
HISTSIZE=50000
HISTFILESIZE=50000
HISTCONTROL=ignoreboth:erasedups   # no duplicates, no lines starting with a space
HISTTIMEFORMAT='%F %T  '
shopt -s histappend checkwinsize globstar autocd cdspell

# completion (pacman: bash-completion; git's comes with git)
[[ -r /usr/share/bash-completion/bash_completion ]] && . /usr/share/bash-completion/bash_completion

alias ls='ls --color=auto'
alias ll='ls -l'
alias grep='grep --color=auto'

# prompt like oh-my-zsh robbyrussell:  ➜  dir git:(branch) ✗
__prompt() {
    local s=$? c='\[\e[1;32m\]' r='\[\e[0m\]' b
    (( s )) && c='\[\e[1;31m\]'
    PS1="$c➜  \[\e[36m\]\W$r "
    if b=$(git symbolic-ref --short -q HEAD 2>/dev/null || git rev-parse --short -q HEAD 2>/dev/null); then
        PS1+="\[\e[1;34m\]git:(\[\e[31m\]$b\[\e[1;34m\])$r "
        [[ -n $(git status --porcelain -uno 2>/dev/null | head -1) ]] && PS1+="\[\e[33m\]✗$r "
    fi
}
PROMPT_COMMAND=__prompt

###############
# aliases     #
###############

alias cl='~/clean.sh'
alias cb='tee >(xclip -selection clipboard)'
alias del='trash-put'
alias v='nvim'
alias z='zathura --fork'
alias t='tmux'
alias tvim='NVIM_APPNAME=nvim-tmux nvim'
# libcups stub: system libcups pulls in gnutls -> leancrypto, whose lc_init hijacks MATLAB licensing (segfault in lc_new_job). Source: matlab/cups_stub.c
alias matlab="LD_LIBRARY_PATH=$HOME/.local/lib/matlab-cups-stub ~/matlab_latest/bin/matlab"
alias eda='docker start iic-osic-tools_xserver_uid_1000 >/dev/null; docker exec -it -w /foss/designs iic-osic-tools_xserver_uid_1000 bash'
alias edat='~/bin/eda-tmux.sh'

###############
# fzf         #
###############

# Ctrl-R history, Ctrl-T file, Alt-C cd, **<Tab> completion
if [[ ${BLE_VERSION-} ]]; then
    ble-import -d integration/fzf-completion
    ble-import -d integration/fzf-key-bindings
else
    eval "$(fzf --bash)"
fi

# fz <ext>: pick a file with fzf (with preview) and open it in the matching app
fz() {
    if [[ -z "$1" ]]; then
        echo "Usage: fz <extension> (e.g., fz pdf)"
        return 1
    fi

    local ext="$1"
    local -A app_map=(
        [pdf]="zathura"
        [png]="feh"
        [jpg]="feh"
        [jpeg]="feh"
        [gif]="feh"
        [mp4]="mpv"
        [mkv]="mpv"
    )
    local app="${app_map[$ext]:-nvim}"

    # clears images from kitty's graphics layer so previews don't stick around
    local wipe_kitty="printf '\x1b_Ga=d\x1b\\\\'"

    local preview_cmd
    case "$ext" in
        png|jpg|jpeg|gif)
            preview_cmd="$wipe_kitty; chafa --format=kitty --size=\${FZF_PREVIEW_COLUMNS}x\${FZF_PREVIEW_LINES} {}" ;;
        pdf)
            preview_cmd="$wipe_kitty; pdftotext {} - | head -n 100" ;;
        *)
            preview_cmd="$wipe_kitty; bat --color=always --style=numbers --line-range=:500 {} 2>/dev/null || cat {} 2>/dev/null" ;;
    esac

    local file
    file="$(fd -t f -e "$ext" | fzf --preview "$preview_cmd" --preview-window=right:60% --border)"
    eval "$wipe_kitty"
    [[ -z "$file" ]] && return

    if [[ "$app" == "nvim" ]]; then
        "$app" "$file"
    else
        "$app" "$file" > /dev/null 2>&1 & disown
    fi
}

###############
# yazi        #
###############

# y: open yazi and cd into the directory it was closed in
y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    command yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

###############
# ble.sh      #
###############

if [[ ${BLE_VERSION-} ]]; then
    bleopt history_share=on              # history shared between open shells, like zsh
    bleopt complete_auto_delay=100       # inline suggestion after 100 ms of no typing

    # colors: only the terminal's 16 palette colors (0-15), so they follow themectl.
    # defaults made builtins bright red and dirs bright blue + underlined, like zsh-syntax-highlighting now
    ble-face -s auto_complete         fg=8                  # suggestion: theme's dim grey, no background
    ble-face -s command_builtin       fg=2
    ble-face -s command_builtin_dot   fg=2,bold
    ble-face -s command_file          fg=2
    ble-face -s command_alias         fg=2
    ble-face -s command_function      fg=2
    ble-face -s command_keyword       fg=4
    ble-face -s command_directory     fg=4
    ble-face -s syntax_error          fg=1,bold             # unknown command / syntax error
    ble-face -s syntax_quoted         fg=3
    ble-face -s syntax_quotation      fg=3
    ble-face -s syntax_param_expansion fg=5
    ble-face -s syntax_tilde          fg=4
    ble-face -s filename_directory    fg=4
    ble-face -s filename_link         fg=6
    ble-face -s filename_executable   fg=2
    ble-face -s filename_url          fg=4
    ble-face -s argument_option       none
    ble-attach
fi
