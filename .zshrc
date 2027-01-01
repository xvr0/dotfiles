###############
# environment #
###############

export EDITOR=nvim

# colorscheme of the whole setup, switch with `themectl <name>` / `themectl toggle`
export THEME="$(cat ~/.local/state/theme/current 2>/dev/null || echo kanagawa-dark)"
export ZSH="$HOME/.oh-my-zsh"

# IHP PDK
export PDK_ROOT="$HOME/pdks/IHP-Open-PDK"
export PDK="ihp-sg13g2"

export ELITBOARDDIR="$HOME/nes/arm/toolchain/bin"

###############
# oh-my-zsh   #
###############

ZSH_THEME="robbyrussell"
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)
source $ZSH/oh-my-zsh.sh

###############
# PATH        #
###############

path=(
  /usr/local/texlive/2024/bin/x86_64-linux
  /sbin /bin /usr/local/sbin /usr/local/bin /usr/bin /usr/sbin
  /usr/bin/site_perl /usr/bin/vendor_perl /usr/bin/core_perl
  $HOME/.cargo/bin
  $HOME/.scripts
  $ELITBOARDDIR
  $HOME/intelFPGA/20.1/modelsim_ase/bin
  $HOME/intelFPGA_lite/20.1/modelsim_ase/bin(N)
  $HOME/intelFPGA_lite/20.1/quartus/bin
)

# >>> juliaup initialize >>>

# !! Contents within this block are managed by juliaup !!

path=("$HOME/.juliaup/bin" $path)
export PATH

# <<< juliaup initialize <<<

if [[ -d $HOME/miniconda3 ]]; then   # laptop; the PC uses micromamba (below)
# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$("$HOME/miniconda3/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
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
    eval "$("$MAMBA_EXE" shell hook --shell zsh --root-prefix "$MAMBA_ROOT_PREFIX" 2>/dev/null)"
    alias mm="micromamba"
    alias mma="micromamba activate"
fi

# after conda so these take precedence over its python etc.
# (N): only if it exists; the PC's directory has a date suffix
path=(
  /opt/riscv-gnu-toolchain-multi*/bin(N)
  $HOME/bin
  $HOME/.local/bin
  $path
)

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

###############
# fzf         #
###############

source <(fzf --zsh)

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
function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    command yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}
alias eda='docker start iic-osic-tools_xserver_uid_1000 >/dev/null; docker exec -it -w /foss/designs iic-osic-tools_xserver_uid_1000 bash'
alias edat='~/bin/eda-tmux.sh'
export PATH=$HOME/riscv/bin:$PATH
export PATH=$HOME/lvas/ModernSystemDesign/riscv-tiny-rv32i/isa/build/lib:$PATH
export PATH=$HOME/lvas/ModernSystemDesign/riscv-vp-plusplus/vp/build/bin:$PATH

export GOWIN_PACK=~/apicula-tlvds/gowin_pack
export OSS_CAD=~/oss-cad-suite
