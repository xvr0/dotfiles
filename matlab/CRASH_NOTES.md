# MATLAB GUI crash on Arch — debugging log

Context for future sessions. Written 2026-10-15.

## Setup at the time
- MATLAB R2024b Update 9 (24.2.0.3212159), installed at `~/matlab_latest`
- Arch Linux, kernel 7.2.9, glibc 2.44+r50, leancrypto 1.9.1, gnutls 3.8.13-3
- X11 / i3, AMD GPU

## Symptom
- `matlab` (desktop GUI) segfaults right after `Xcb GLX gl-integration successfully initialized`.
- `matlab -nodesktop` and `-batch` work.
- Crash dump (`~/matlab_crash_dump.<pid>-1`) top frames:
  ```
  [0] libmwlmgrimpl.so  lc_new_job+216
  [1] libinstutil.so    Java_com_mathworks_instutil_system_HostIdProviderImpl_getHostId
  ```

## Root cause: `lc_init` symbol clash
- MATLAB's FlexLM license library
  `bin/glnxa64/matlab_startup_plugins/lmgrimpl/libmwlmgrimpl.so` exports **and**
  calls `lc_init` through the PLT (`R_X86_64_JUMP_SLOT`), so another library
  that is already loaded can override it.
- System `libleancrypto.so` also exports `lc_init` (`lc_init@@LIBLEANCRYPTO_1.x`).
- Load chain in the GUI process:
  `libcef.so` (MATLAB's embedded Chromium) → NEEDED `libcups.so.2` (system)
  → `libgnutls.so.30` → `libleancrypto.so`.
  These load before the license plugin, so `lc_new_job` calls leancrypto's
  `lc_init` and crashes. `-nodesktop` doesn't load libcef, so it works.
- Started after leancrypto updates (1.8.0 → 1.9.0 on 2026-09-11, → 1.9.1 on 2026-10-05).
- The old alias made it worse: `LD_PRELOAD=/usr/lib/libgnutls.so.30 ...` loads
  leancrypto at process start.

### Proof / how to re-verify
```sh
# reproduces the exact crash (lc_new_job+216) in batch mode:
LD_PRELOAD=/usr/lib/libleancrypto.so.1.9 ~/matlab_latest/bin/matlab -batch \
  "h=com.mathworks.instutil.system.HostIdProviderImpl(fullfile(matlabroot,'bin',computer('arch'))); disp(char(h.getLockingString()))"

# still clashing? (prints lc_init if both export it)
comm -12 <(nm -D --defined-only ~/matlab_latest/bin/glnxa64/matlab_startup_plugins/lmgrimpl/libmwlmgrimpl.so | awk '{print $NF}' | sort -u) \
         <(nm -D --defined-only /usr/lib/libleancrypto.so | awk '{print $NF}' | sed 's/@.*//' | sort -u)

# who loads leancrypto into the GUI?
LD_DEBUG=files LD_DEBUG_OUTPUT=/tmp/ldd ~/matlab_latest/bin/matlab -nosplash -desktop
grep -h -E 'file=lib(cups|gnutls|leancrypto)' /tmp/ldd.*
```

## Fix (in use)
A no-op `libcups.so.2` stub so libcef never loads the system cups library, and
so never loads gnutls or leancrypto:
- Source: `~/dotfiles/matlab/cups_stub.c` (one `return 0` function for every cups symbol libcef imports)
- Built to: `~/.local/lib/matlab-cups-stub/libcups.so.2`
  ```sh
  gcc -shared -fPIC -O2 -Wl,-soname,libcups.so.2 \
      -o ~/.local/lib/matlab-cups-stub/libcups.so.2 ~/dotfiles/matlab/cups_stub.c
  ```
- Alias in `.zshrc`:
  `alias matlab="LD_LIBRARY_PATH=$HOME/.local/lib/matlab-cups-stub ~/matlab_latest/bin/matlab"`
- Downside: MATLAB sees no printers. `system('lp ...')` from inside MATLAB may fail.

### If a new MATLAB version breaks the stub
libcef may import new cups symbols. Regenerate the source:
```sh
{ echo '/* no-op libcups for MATLAB, see CRASH_NOTES.md */'
  for s in $(nm -D --undefined-only ~/matlab_latest/bin/glnxa64/libcef.so | awk '$2~/^(cups|ipp|http|ppd)/{print $2}'); do
    echo "void *$s(void) { return 0; }"; done; } > ~/dotfiles/matlab/cups_stub.c
```
then rebuild with the gcc command above.

## Things tried that did NOT help
- Bringing down `tailscale0` (tunnel interface without a MAC address)
- Dummy `eth0` interface with a fixed MAC address
- `LD_PRELOAD` of system `libstdc++.so.6` / `libgcc_s.so.1`
- `GLIBC_TUNABLES=glibc.malloc.tcache_count=0`, `glibc.malloc.hugetlb=0`
- Executable-stack check: `libmwlmgrimpl.so` has no execstack flag (GNU_STACK RW), so the glibc ≥2.41 execstack change is not the cause
- `LD_PRELOAD` of `libmwlmgrimpl.so` itself fixed the license call but broke
  MathWorksServiceHost and subprocesses (undefined `libut.so` symbols), so it's unusable

## Separate unresolved problem
Every MATLAB session (including `-batch`, `-nojvm`) aborts on **exit** with
`free(): chunks in smallbin corrupted`, while `libmwsearch_path_impl.so` tears down.
It doesn't affect work during the session. A MathWorks thread reports the same on newer
glibc (2.43+, R2025b), and the workaround suggested there is LD_PRELOAD of tcmalloc (untested here).

## References
- https://www.mathworks.com/matlabcentral/discussions/general/887876-matlab-crash-on-ubuntu-26-04-free-chunks-in-smallbin-corrupted
- https://github.com/goatnath/MATLAB-Installation-guide (mentions the lc_init / libleancrypto clash)
- https://bbs.archlinux.org/viewtopic.php?id=303177
