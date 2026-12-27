# Setting up / syncing another machine

Written for a local coding agent (or a human) on the **PC**. The laptop is the
reference: after this, pulling the repo should be all that is needed.

Same on both: Arch, i3 on X11 (`startx`), kitty, tmux, bash (ble.sh), nvim, yazi, zathura.
Different on the PC: NVIDIA GPU with CUDA, no battery, no internal (eDP) panel,
other monitors/DPI.

## Rules

- **If laptop and PC differ and it is unclear which is right, the laptop's version wins.**
- **Never discard PC-only changes.** The PC has not been synced for a long time.
  Save its state first (step 1) and show the user the differences that matter.
- Don't touch the NVIDIA driver, CUDA, Xorg GPU config, conda envs or kernel setup.
- Ask before installing packages, using sudo, or overwriting anything outside the links.
- This repo is **public**: no keys, tokens, e-mail addresses or licenses in it.

## 1. Save the state of the PC

```sh
ls -la ~ ~/.config | grep -- '->'        # where do the current links point?
```

The repo must end up in `~/dotfiles` (`themectl` uses that path). An older clone may
be elsewhere, e.g. `~/.config/dotfiles`. In the existing clone:

```sh
git status && git stash list && git log --oneline origin/main..   # local work?
git switch -c pc-before-sync
git add -u && git commit -m "pc: state before sync"     # check for secrets first
# not `git add -A`: there may be big build folders inside the clone
```

Keep that branch local. Look for configs that are real files instead of links too
(`~/.xinitrc`, `~/.config/picom`, ...): `link.sh` backs them up, but they may contain
PC-specific settings (monitor layout, NVIDIA options) that have to be kept.

## 2. Get the current version

- Clone already in `~/dotfiles`: `git switch main && git pull --ff-only`
  (if `main` has diverged: ask the user, don't force anything).
- Otherwise: `git clone https://github.com/xvr0/dotfiles ~/dotfiles`, keep the old clone.

Then go through `git diff pc-before-sync main` (or diff the two directories) and list what
only existed on the PC. Ask the user what to carry over.

## 3. Link

```sh
cd ~/dotfiles
./link.sh --check     # only reports
./link.sh             # links; whatever was in the way goes to ~/.dotfiles-backup/<time>/
```

GTK settings and `.Xresources` are copied from `seed/` only if they don't exist.
They are intentionally not links: `themectl` rewrites the former, the latter is per machine.

## 4. Packages the configs need

`pacman -T <list>` prints the ones that are missing.

```sh
# desktop
pacman -T i3-wm i3blocks dunst libnotify picom feh kitty alacritty xdotool xclip jq bc \
  scrot v4l-utils screenkey imagemagick brightnessctl libpulse lm_sensors networkmanager \
  xorg-xinit xorg-xrandr xorg-xrdb xorg-xset xorg-xmodmap \
  gsettings-desktop-schemas xdg-desktop-portal-gtk adwaita-fonts
# terminal
pacman -T bash-completion zsh tmux fzf fd bat ripgrep chafa poppler trash-cli yazi zathura zathura-pdf-poppler \
  github-cli mpv
# nvim and what it calls
pacman -T git gcc make cmake clang gdb nodejs npm unzip wget python-black verilator typst \
  texlive-binextra jdk-openjdk
# AUR
pacman -T neovim-git neovim-remote brave-bin xhidecursor kanagawa-gtk-theme-git
```

- Font: JetBrainsMono Nerd Font (laptop: in `~/.local/share/fonts/nerd-fonts`; or package
  `ttf-jetbrains-mono-nerd`). Check: `fc-match JetBrainsMonoNerdFontMono`.
- `tree-sitter` CLI, needed by nvim-treesitter to build parsers (laptop: from cargo; PC: `tree-sitter-cli`).
- `feh` draws the theme background; without it `themectl` still creates the image but nothing shows it.
- Not used on the laptop any more, bindings removed from the i3 config: `rofi`, `i3lock`,
  `playerctl`, `alsa-utils`, `dex`, `polkit-gnome`, `power-profiles-daemon`, `ranger`, `zed`,
  `logiops`. Don't install them, and don't remove them if the PC has them. If the PC relied on
  one of those bindings (lock screen, power menu, media keys), tell the user.

### Full comparison with the laptop

`packages/pacman.txt` and `packages/aur.txt` list everything explicitly installed on the
laptop (cleaned up), `packages/laptop-only.txt` what only its hardware needs.

```sh
cd ~/dotfiles
list() { grep -hv '^#' "$@" | sort -u; }
comm -23 <(list packages/pacman.txt packages/aur.txt) <(pacman -Qq | sort)    # missing on the PC
comm -13 <(list packages/*.txt) <(pacman -Qqe | sort)                         # only on the PC
```

Show the user both lists and let them choose; don't install or remove in bulk. NVIDIA and
CUDA packages only exist on the PC and stay. Before any `pacman -Rs`, look at the complete
list with `pacman -Rsp`: on the laptop it would have removed the JDK along the way.

## 5. Installed outside pacman

```sh
# ble.sh: autosuggestions + syntax highlighting for bash (.bashrc loads it from ~/.local)
[ -f ~/.local/share/blesh/ble.sh ] || { d=$(mktemp -d) && git clone --recursive --depth 1 --shallow-submodules https://github.com/akinomyoga/ble.sh.git $d/ble.sh && make -C $d/ble.sh install PREFIX=$HOME/.local; }
chsh -s /bin/bash   # login shell; back to zsh: chsh -s /usr/bin/zsh

# oh-my-zsh + plugins, only for zsh (.zshrc is kept; the i3 scripts use zsh directly) (KEEP_ZSHRC: leave the linked .zshrc alone)
[ -d ~/.oh-my-zsh ] || RUNZSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
P=~/.oh-my-zsh/custom/plugins
[ -d $P/zsh-autosuggestions ]     || git clone https://github.com/zsh-users/zsh-autosuggestions $P/zsh-autosuggestions
[ -d $P/zsh-syntax-highlighting ] || git clone https://github.com/zsh-users/zsh-syntax-highlighting $P/zsh-syntax-highlighting

# tmux plugins
[ -d ~/.tmux/plugins/tpm ] || git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
~/.tmux/plugins/tpm/bin/install_plugins

# nvim plugins at the versions in lazy-lock.json
nvim --headless "+Lazy! restore" +qa
```

Language servers, inside nvim:

```
:MasonInstall bash-language-server css-lsp html-lsp jdtls julia-lsp lua-language-server matlab-language-server prettier pyright rust_hdl stylua texlab tinymist typescript-language-server verible
```

git: set `user.name` / `user.email` (ask the user, `.gitconfig` is not in this public repo),
`git config --global core.editor nvim`, then `gh auth login && gh auth setup-git`.
Use a separate SSH key per machine.

## 6. Theme

```sh
~/.scripts/themectl kanagawa-dark     # or: themectl list
```

Required once: it generates `~/.local/state/theme/*`, which i3, i3blocks, kitty, tmux,
dunst, zathura and nvim include. Brave: load `~/dotfiles/themes/brave/theme` and
`~/dotfiles/themes/brave/typst` as unpacked extensions (`brave://extensions`, developer mode).

Icons and cursor (`Dracula`, `Dracula-cursors`) are not in the repo (22 MB). Copy from the
laptop: `rsync -a laptop:.icons/ ~/.icons/`.

## 7. System files (sudo, ask first)

```sh
# German layout, Caps Lock and Escape swapped (same as system/00-keyboard.conf)
sudo localectl set-x11-keymap de "" "" caps:swapescape
# FPGA programmers (USB Blaster, Tang Nano / FTDI); only if used on the PC
sudo cp ~/dotfiles/system/udev/*.rules /etc/udev/rules.d/ && sudo udevadm control --reload
# phone as camera (mod+Print on the laptop, mod+Shift+Print on the PC): /dev/video10 at every boot; needs scrcpy, v4l2loopback-dkms,
# python-opencv (key s: sketch-clean)
# and USB debugging allowed on the phone
sudo cp -r ~/dotfiles/system/v4l2loopback/* /etc/
```

`99-openfpgaloader.rules` uses group `plugdev`, which Arch doesn't have by default.

## 8. What is different on the PC

| What | Where | On the PC |
|---|---|---|
| DPI | `~/.Xresources` (own file) | not seeded without an eDP panel; create one only if text is too small |
| Brave scaling | `i3/config`, `$mod+w` | automatic: 2 with an eDP panel, else 1 |
| DPI toggle | `i3/scripts/dpi-toggle.sh` | values 92/181 are for the laptop |
| Monitor layout | `~/.screenlayout/monitor.sh` (not in the repo) | i3 runs it at login if it exists; keep the PC's own |
| HDMI auto-mirror | `bin/hdmi -watch` | turns itself off without an eDP panel |
| Battery block | `battery-pinebook-pro` | hides itself without `BAT0` |
| Brightness / keyboard light | `brightnessctl` bindings | no effect, harmless |
| Username | `xvr` instead of `xaver` | `.zshrc` uses `$HOME`; don't write `/home/xaver` into tracked files |
| Caps/Escape swap | `home/xinitrc` | set there if the system keyboard config doesn't do it |
| Python envs | `.zshrc` | micromamba (`mm`, `mma`) instead of miniconda, detected automatically |

If a tracked file needs a PC-specific value, don't just edit it: that conflicts on the next
pull. Make the config detect the machine (as the HDMI and battery lines do) or read an
untracked file, and commit that.

## 9. Tools the configs point to (only if used on the PC)

Missing ones do no harm, only the matching alias or keybinding fails.

| Path | Used by | Source |
|---|---|---|
| `~/miniconda3` | `.zshrc` | Miniconda installer; keep the PC's CUDA envs |
| `~/.juliaup` | `.zshrc`, julia LSP | juliaup |
| `~/hdlvis` | nvim `:HDLpreview` | own project, **no git remote**: rsync from the laptop |
| `texpresso` | nvim `<leader>tx` | github.com/let-def/texpresso |
| `~/pdks/IHP-Open-PDK` | `$PDK_ROOT`, ngspice | github.com/IHP-GmbH/IHP-Open-PDK; link `~/.spiceinit` to `ihp-sg13g2/libs.tech/ngspice/.spiceinit` in it |
| iic-osic-tools container, `~/eda/designs` | `eda`, `edat` | github.com/iic-jku/iic-osic-tools, `start_x.sh` |
| `~/oss-cad-suite`, `~/apicula-tlvds` | `$OSS_CAD`, `$GOWIN_PACK` | YosysHQ/oss-cad-suite-build; apicula fork: rsync |
| `/opt/riscv-gnu-toolchain-multi`, `~/riscv` | PATH | rsync or build riscv-gnu-toolchain |
| `~/.local/src/whisper.cpp`, `~/.local/share/whisper/` | `$mod+y` subtitles, `$mod+Shift+y` dictation | see **Local speech-to-text** below |
| `~/matlab_latest` | `matlab` alias, `$mod+m` | low priority. If the GUI segfaults at start: `git show 73266b0:matlab/CRASH_NOTES.md` |

### Local speech-to-text (subtitles, dictation)

`i3/scripts/whisper-live` runs a whisper.cpp server and transcribes utterances cut at speech
pauses. `subtitles` (`$mod+y`) reads what is playing, `dictate` (`$mod+Shift+y`) the mic. Both
first ask for the language in an i3 mode: `d` deutsch, `e` english, `a` auto, and for
subtitles `Shift+` keeps the sound on. Needs `xclip xdotool libnotify libpulse kitty` (all in
step 4) and `python-numpy`.

The laptop builds for the CPU, which is why subtitles use `small` there. The PC has an NVIDIA
GPU: build with CUDA and use `large-v3-turbo` for both (much better in German and in meetings,
on a desktop GPU it should keep up with live speech easily).

```sh
sudo pacman -S --needed cuda python-numpy     # user runs sudo; cuda goes to /opt/cuda
git clone --depth 1 https://github.com/ggml-org/whisper.cpp ~/.local/src/whisper.cpp
cd ~/.local/src/whisper.cpp
cmake -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DGGML_CUDA=ON \
  -DCMAKE_CUDA_COMPILER=/opt/cuda/bin/nvcc -DCMAKE_CUDA_ARCHITECTURES=native
cmake --build build -j --target whisper-server whisper-cli

mkdir -p ~/.local/share/whisper && cd ~/.local/share/whisper
curl -LO https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo.bin
echo large-v3-turbo > model                   # untracked, per machine: model for both modes
```

Check that the GPU is used (should say `CUDA` and take well under a second):

```sh
~/.local/src/whisper.cpp/build/bin/whisper-cli -m ~/.local/share/whisper/ggml-large-v3-turbo.bin \
  -l en -f ~/.local/src/whisper.cpp/samples/jfk.wav 2>&1 | grep -E "CUDA|total time|fellow"
```

- If the build can't find CUDA from the micromamba envs, make sure `/opt/cuda/bin/nvcc` is
  the one used (`-DCMAKE_CUDA_COMPILER` above) and no env is active.
- Laptop (CPU) instead: same commands without the three CUDA options, and models `small` +
  `large-v3-turbo-q5_0`, no `model` file.
- Model for one run only: `SUBS_MODEL=<name> subtitles de`.

## 10. Check

```sh
~/dotfiles/link.sh --check          # ok: everything in place
i3 -C                               # no errors
bash -ic 'echo $THEME'              # theme name, no error messages
nvim --headless +qa                 # no errors; then :checkhealth in nvim
git -C ~/dotfiles status            # clean
```

Restart X once, then try: `$mod+Return`, `$mod+d`, `$mod+u`, right Ctrl (unicode picker),
`y` in the shell, opening a PDF, `themectl toggle`.

Finally report: what was backed up, which PC-only settings were found, what was skipped.

## Day to day

```sh
cd ~/dotfiles && git pull && ./link.sh      # get changes
git add -A && git commit && git push        # share changes
```

New config: move it into the repo, add a line to `LINKS` in `link.sh`, run `./link.sh`.
Programs that save settings by replacing the file can turn a link back into a normal file
(`mimeapps.list` is the likely one); `./link.sh --check` finds that.
