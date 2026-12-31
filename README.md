# bloodfetch

**The machine, in Blood red.**

`bloodfetch` is a neofetch-style system fetch tool written from scratch in
[Blood](https://blood-lang.org). One static binary, zero runtime
dependencies, no shelling out to `neofetch`/`fastfetch`. Core readings come
straight from `/proc`, `/sys`, `/etc/os-release`, two libc calls, and the
environment.

```
         ▄▄▄▄            phall@gcp-dev
     ▄██ ████ ██▄        ──────────────────────────────
   ████▀ ▀▀▀▀ ▀████      OS:       Ubuntu 26.04.1 LTS x86_64
 ▄███▀          ▀███▄    Host:     Google Compute Engine
▄███              ███▄   Kernel:   7.0.0-1022-gcp
███                ███   Uptime:   6d 14h 26m
███                ███   Packages: 1169 (dpkg)
▀█▄▄              ▄▄█▀   Shell:    zsh 5.9
 ████            ████    Terminal: phux 0.192.4
 ▀▀▀▀▄▄        ▄▄▀▀▀▀    CPU:      Intel Xeon Platinum 8581C CPU @ 2.10GHz
    ▀████████████▀                 (32 cores)
      ▀▀▀▀▀▀▀▀▀▀         Memory:   ██░░░░░░░░  24% 60.4 GiB / 251.7 GiB
                         Swap:     █░░░░░░░░░  12% 2.0 GiB / 16.0 GiB
                         Disk /:   █████░░░░░  53% 102.8 GiB / 192.9 GiB
                         Local IP: 10.70.0.3, 100.91.85.82,
                                   fd7a:115c:a1e0::8e31:5553
```

The real output is truecolor (or xterm-256): a Blood-red gradient logo, a
gradient rule under `user@host`, ramp-coloured labels, gradient meter fills,
and a two-row 16-colour palette strip. The preview above is the plain-text
fallback because a README cannot glow.

## Highlights

- **Blood ramp everywhere**: `#ff5e8a → #ff2a5c → #e01239 → #960c2a → #52071a`
  across the logo, header rule, row labels, and meter fills.
- **Responsive**: logo beside the readings on wide terminals, stacked when
  narrow, logo dropped when it would not fit. Values wrap with a hanging
  indent and are measured in real terminal cells (grapheme clusters, East
  Asian widths).
- **20 built-in logos**: the branded blood drop + wordmark, plus Ubuntu,
  Debian, Arch, Fedora, NixOS, Mint, Manjaro, openSUSE, Alpine, Gentoo, Void,
  Kali, Pop!_OS, EndeavourOS, Rocky, AlmaLinux, CentOS, elementary, Zorin.
  `--logo auto` follows `/etc/os-release` `ID`, then `ID_LIKE`, then falls
  back to `blood`.
- **Graceful data**: missing GPU, battery, desktop, packages, swap, DMI, or
  IPv6 simply drops the row; the rest of the fetch still renders.
- **Scriptable**: `--json` emits the full structured reading; `--no-color`
  emits zero ANSI bytes.
- **Color contract**: honours `NO_COLOR`, `FORCE_COLOR`, `CLICOLOR_FORCE`,
  `CLICOLOR=0`, `TERM=dumb`, and terminal detection via the Blood stdlib.
  Truecolor when `COLORTERM` says truecolor/24bit or `TERM` names a
  truecolor-capable terminal; otherwise xterm-256 quantisation.

## Install

Download the prebuilt static Linux binary:

```sh
curl -fsSL https://raw.githubusercontent.com/phall1/bloodfetch/main/install.sh | sh
```

It lands in `~/.local/bin` (override with `BLOODFETCH_PREFIX`). Supported
release targets: `linux-x86_64` and `linux-arm64` (both musl static builds).

## Build from source

Needs the Blood toolchain `0.0.23`:

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood pkg fetch
blood build --release -o bloodfetch
```

No dependencies beyond the Blood toolchain are required.

## Usage

```
bloodfetch [OPTIONS]

  --logo <name>    logo to draw: auto (default), blood, or a distro
  --no-logo        do not draw a logo
  --no-color       disable ANSI colour
  --compact        essentials only: no extra rows, meters, or palette
  --json           print the readings as JSON and exit
  --width <cols>   lay out for this width (20-500); default is the terminal
  --list-logos     list the built-in logos and exit
  -h, --help       show help and exit
  -V, --version    show version and exit
```

Examples:

```sh
bloodfetch
bloodfetch --compact --no-logo
bloodfetch --logo arch --width 72
bloodfetch --json | jq .memory_used_bytes
```

`--logo` accepts any catalog id plus aliases such as `linuxmint`/`lmde`,
`pop-os`/`pop!_os`, `opensuse-tumbleweed`/`suse`, `almalinux`, `rockylinux`,
and `endeavour`.

### JSON shape

```json
{
  "user": "phall",
  "host": "gcp-dev",
  "host_model": "Google Compute Engine",
  "os": "Ubuntu 26.04.1 LTS x86_64",
  "distro": "ubuntu",
  "distro_like": "debian",
  "arch": "x86_64",
  "kernel": "7.0.0-1022-gcp",
  "uptime_seconds": 552386,
  "uptime": "6d 14h 26m",
  "packages": 1169,
  "package_manager": "dpkg",
  "shell": "zsh 5.9",
  "terminal": "phux 0.192.4",
  "desktop": null,
  "cpu": "Intel Xeon Platinum 8581C CPU @ 2.10GHz (32 cores)",
  "cpu_cores": 32,
  "gpu": null,
  "memory_used_bytes": 64873852928,
  "memory_total_bytes": 270245220352,
  "swap_used_bytes": 2013261824,
  "swap_total_bytes": 17179865088,
  "disk_used_bytes": 110381944832,
  "disk_total_bytes": 207071854592,
  "ip_addresses": ["10.70.0.3", "100.91.85.82", "fd7a:115c:a1e0::8e31:5553"],
  "battery": null
}
```

## What gets read, and how

| Row | Source |
| --- | --- |
| OS | `/etc/os-release` (or `/usr/lib/os-release`), plus CPU arch |
| Host | `/sys/devices/virtual/dmi/id/{sys_vendor,product_name}` or `/proc/device-tree/model` |
| Kernel | `/proc/sys/kernel/osrelease` |
| Uptime | `/proc/uptime` |
| Packages | `/var/lib/dpkg/status`, `/var/lib/pacman/local`, `/lib/apk/db/installed`, or `rpm -qa` |
| Shell | `$SHELL` + optional `<shell> --version` (200 ms timeout) |
| Terminal | `$TERM_PROGRAM`/`$TERM_PROGRAM_VERSION` and terminal-specific env vars, then `$TERM` |
| Desktop | XDG session env vars, falling back to scanning `/proc/*/comm` for a known WM |
| CPU | `/proc/cpuinfo` (+ `cpufreq/scaling_cur_freq`, `std.os.cpu_count()` fallback) |
| GPU | `/proc/driver/nvidia/gpus`, `/sys/class/drm/card*`, `/sys/bus/pci/devices` class `0x03` |
| Memory / Swap | `/proc/meminfo` (`MemAvailable` with reclaimable fallback) |
| Disk | `statvfs("/")` via FFI |
| Local IP | `/proc/net/fib_trie` local hosts + `/proc/net/if_inet6`, loopback/link-local filtered |
| Battery | `/sys/class/power_supply/*` (`capacity`, else `energy_*`/`charge_*`) |
| Terminal width | `ioctl(TIOCGWINSZ)` on stdout, then `$COLUMNS`, then 80 |

## Project layout

```
cli.blood        flags, help text, logo catalog listing
collect.blood    /proc, /sys, env probing, statvfs, optional helpers
parse.blood      pure parsers and formatters (os-release, cpuinfo, meminfo, sizes, IPs…)
model.blood      Fetch/Battery structs with std.Json derive
logo.blood       logo registry, aliases, auto-resolution, and ASCII art constants
theme.blood      Blood ramp, truecolor/256 SGR encoders, ANSI palette swatches
layout.blood     grapheme-aware width, wrapping, padding
render.blood     row selection, meters, palette, responsive side-by-side/stacked layout
main.blood       entry point and flag dispatch
*_tests.blood    55 unit/integration tests
```

## Development

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood check
blood test
blood lint
blood build --release -o bloodfetch
```

Tests cover parsing edge cases, size/unit formatting, CPU case cleanup, logo
catalog/alias resolution, width invariants across 20–120 columns for every
layout mode, ANSI/truecolor/256 output, CLI validation, JSON serialisation,
and a live probe of the current host.

## Caveats

- **Linux-first.** Core probes read `/proc` and `/sys`; the release matrix
  ships Linux musl binaries only. macOS/BSD are not supported yet.
- GPU names are generic for real hardware (`NVIDIA GPU`, `AMD GPU`, `Intel
  GPU`) except NVIDIA, where the model is read from
  `/proc/driver/nvidia/gpus/*/information`; virtual GPUs are named by
  PCI/driver heuristic.
- Package counts reflect the first package manager found (dpkg → pacman → apk
  → rpm). Flatpak/Snap/Nix counts are not included.
- Shell version detection runs `<shell> --version`; unavailable or slow shells
  fall back to the shell name only.
- Release binaries are built for Linux only. The release workflow starts
  manually (`workflow_dispatch`): bump `version` in `package.blood`, run it,
  and it publishes `vX.Y.Z` with static musl binaries and checksums.

## License

MIT
