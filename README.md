# bloodfetch

**The machine, in Blood red.**

`bloodfetch` is a neofetch-style system fetch tool written from scratch in
[Blood](https://blood-lang.org), and a reusable pure Blood library for rendering
system fetches. The CLI is one static binary with zero runtime dependencies:
no shelling out to `neofetch`/`fastfetch`, no config files. Core readings come
straight from `/proc`, `/sys`, `/etc/os-release`, two libc calls, and the
environment.

```
         ▄▄▄▄            phall@gcp-dev
     ▄██ ████ ██▄        ──────────────────────────────
   ████▀ ▀▀▀▀ ▀████      OS:        Ubuntu 26.04.1 LTS x86_64
 ▄███▀          ▀███▄    Host:      Google Compute Engine
▄███              ███▄   Kernel:    7.0.0-1022-gcp
███                ███   Uptime:    6d 14h 56m
███                ███   Load:      10.17 9.71 7.14
▀█▄▄              ▄▄█▀   Processes: 469
 ████            ████    Packages:  1169 (dpkg)
 ▀▀▀▀▄▄        ▄▄▀▀▀▀    Shell:     zsh 5.9
    ▀████████████▀       Terminal:  phux 0.192.4
      ▀▀▀▀▀▀▀▀▀▀         CPU:       Intel Xeon Platinum 8581C CPU @ 2.10GHz
                                    (32 cores)
                         Temp:      30°C
                         Memory:    ██░░░░░░░░  24% 61.4 GiB / 251.7 GiB
                         Swap:      █░░░░░░░░░  12% 2.0 GiB / 16.0 GiB
                         Disk /:    ██████░░░░  56% 108.8 GiB / 192.9 GiB
                         Local IP:  10.70.0.3, 100.91.85.82,
                                    fd7a:115c:a1e0::8e31:5553
```

The real output is truecolor (or xterm-256): a themed gradient logo, a
gradient rule under `user@host`, ramp-coloured labels, gradient meter fills,
and a two-row 16-colour palette strip. The preview above is the plain-text
fallback because a README cannot glow.

## Highlights

- **Six themed palettes, still unmistakably Blood by default**: `blood`
  (`#ff5e8a → #ff2a5c → #e01239 → #960c2a → #52071a`), `ember`, `frost`,
  `ghost`, `plasma`, `toxin`. `--theme <id>` switches logo, header rule, row
  labels, meter fills, values, and dim cells together. `--list-themes` shows
  every palette's hex stops. Aliases like `red`, `fire`, `ice`, `mono`,
  `violet`, and `venom` work too.
- **More real readings**: load average (`/proc/loadavg`), process count
  (numeric `/proc` entries), and hardware temperature (hwmon / thermal zones),
  alongside OS, host model, kernel, uptime, packages, shell, terminal, desktop,
  CPU, GPU, memory, swap, root disk, local IPs, and battery. Missing data drops
  its row gracefully.
- **Responsive**: logo beside the readings on wide terminals, stacked when
  narrow, logo dropped when it would not fit. Values wrap with a hanging
  indent and are measured in real terminal cells (grapheme clusters, East
  Asian widths).
- **20 built-in logos**: the branded blood drop + wordmark, plus Ubuntu,
  Debian, Arch, Fedora, NixOS, Mint, Manjaro, openSUSE, Alpine, Gentoo, Void,
  Kali, Pop!_OS, EndeavourOS, Rocky, AlmaLinux, CentOS, elementary, Zorin.
  `--logo auto` follows `/etc/os-release` `ID`, then `ID_LIKE`, then falls
  back to `blood`.
- **Library-first**: the root `bloodfetch` package is pure (`caps: []`, no
  FFI, no host access). Give it a `Fetch`, a `Theme`, and a width; get back a
  ready-to-print string. Reuse it in a TUI, a status panel, a test fixture, or
  a report about another machine.
- **Scriptable**: `--json` emits every reading; `--no-color` emits zero ANSI
  bytes.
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
blood build bloodfetch_cli.main --release -o bloodfetch
```

The workspace has no external dependencies beyond the Blood toolchain.

## Usage

```
bloodfetch [OPTIONS]

  --logo <name>    logo to draw: auto (default), blood, or a distro
  --no-logo        do not draw a logo
  --no-color       disable ANSI colour
  --compact        essentials only: no extra rows, meters, or palette
  --json           print the readings as JSON and exit
  --width <cols>   lay out for this width (20-500); default is the terminal
  --theme <name>   palette theme (default: blood)
  --list-logos     list the built-in logos and exit
  --list-themes    list the built-in themes and palette stops, then exit
  -h, --help       show help and exit
  -V, --version    show version and exit
```

Examples:

```sh
bloodfetch
bloodfetch --theme frost --logo arch --width 72
bloodfetch --compact --no-logo
bloodfetch --list-themes
bloodfetch --json | jq .memory_used_bytes
```

`--logo` accepts any catalog id plus aliases such as `linuxmint`/`lmde`,
`pop-os`/`pop!_os`, `opensuse-tumbleweed`/`suse`, `almalinux`, `rockylinux`,
and `endeavour`. `--theme` accepts the six theme ids and aliases such as
`default`/`red`, `fire`, `ice`/`blue`, `mono`/`grey`, `violet`/`purple`, and
`toxic`/`neon`.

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
  "uptime_seconds": 572195,
  "uptime": "6d 14h 56m",
  "load_average": "10.17 9.71 7.14",
  "processes": 469,
  "packages": 1169,
  "package_manager": "dpkg",
  "shell": "zsh 5.9",
  "terminal": "phux 0.192.4",
  "desktop": null,
  "cpu": "Intel Xeon Platinum 8581C CPU @ 2.10GHz (32 cores)",
  "cpu_cores": 32,
  "gpu": null,
  "memory_used_bytes": 65975795712,
  "memory_total_bytes": 270245220352,
  "swap_used_bytes": 2100801536,
  "swap_total_bytes": 17179865088,
  "disk_used_bytes": 116792987648,
  "disk_total_bytes": 207071854592,
  "ip_addresses": ["10.70.0.3", "100.91.85.82", "fd7a:115c:a1e0::8e31:5553"],
  "temperature_c": 30,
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
| Load | first three fields of `/proc/loadavg` |
| Processes | count of numeric `/proc/<pid>` directories |
| Packages | `/var/lib/dpkg/status`, `/var/lib/pacman/local`, `/lib/apk/db/installed`, or `rpm -qa` |
| Shell | `$SHELL` + optional `<shell> --version` (200 ms timeout) |
| Terminal | `$TERM_PROGRAM`/`$TERM_PROGRAM_VERSION` and terminal-specific env vars, then `$TERM` |
| Desktop | XDG session env vars, falling back to scanning `/proc/*/comm` for a known WM |
| CPU | `/proc/cpuinfo` (+ `cpufreq/scaling_cur_freq`, `std.os.cpu_count()` fallback) |
| GPU | `/proc/driver/nvidia/gpus`, `/sys/class/drm/card*`, `/sys/bus/pci/devices` class `0x03` |
| Temp | `/sys/class/hwmon/hwmon*/temp1_input`, then `/sys/class/thermal/thermal_zone*/temp` |
| Memory / Swap | `/proc/meminfo` (`MemAvailable` with reclaimable fallback) |
| Disk | `statvfs("/")` via FFI |
| Local IP | `/proc/net/fib_trie` local hosts + `/proc/net/if_inet6`, loopback/link-local filtered |
| Battery | `/sys/class/power_supply/*` (`capacity`, else `energy_*`/`charge_*`) |
| Terminal width | `ioctl(TIOCGWINSZ)` on stdout, then `$COLUMNS`, then 80 |

## Use it as a library

The workspace deliberately separates the pure parts from the host:

- **`bloodfetch`** (root package) — pure core: data model, parsers, layout,
  themes, logo registry, renderer. `caps: []`, no FFI. Safe in any Blood
  program or test.
- **`bloodfetch.probe`** (`probe/`) — Linux host adapter: `/proc`, `/sys`, env,
  two optional helpers, terminal width, color policy. Depends on `bloodfetch`;
  core never calls back into it.
- **`bloodfetch-cli`** (`cmd/bloodfetch-cli/`) — thin executable using
  `std.cli` (`@derive(cli.Command)`); depends on both.

```blood
// A pure render: supply your own Fetch (Fetch.empty() has every optional field)
let f = bloodfetch.Fetch.empty()
f.user = "ada"
f.host = "analytical-engine"
f.os = "Linux x86_64"
let text = bloodfetch.render_fetch(f, bloodfetch.RenderOpts {
    width: 80,
    color: bloodfetch.ColorPlan.off(),
    compact: false,
    logo: bloodfetch.find("ubuntu"),
    theme: bloodfetch.Theme.frost(),
})
```

For live readings of the current Linux host:

```blood
// In your `main`, alongside the std host layers:
provide { std.sys.Host, std.os.Libc, std.mem.Arena, bloodfetch.probe.HostSys } {
    let f = bloodfetch.probe.collect()
    let text = bloodfetch.render_fetch(f, bloodfetch.RenderOpts {
        width: bloodfetch.probe.terminal_width(),
        color: bloodfetch.probe.color_plan(false),
        compact: false,
        logo: bloodfetch.resolve_logo(f, "auto", false),
        theme: bloodfetch.find_theme("plasma") ?? bloodfetch.Theme.blood(),
    })
    // write `text` with std.sys.Stdio.write_out_or_broken_pipe
}
```

Public seams worth knowing:

- `Fetch`, `Battery`, `Fetch.empty()` — the value boundary between collection
  and presentation. Every field is public; optional readings are `Option`.
- `RenderOpts { width, color, compact, logo, theme }`,
  `render_fetch(fetch, opts) -> str`, `resolve_logo(fetch, requested, no_logo)`.
- `Row { label, value, percent }` and `build_rows(fetch, compact)` — the same
  row selection and ordering behind the CLI, for callers building their own
  presentation.
- `Theme` is plain data (`stops: [Rgb; 5]`, `value`, `dim`, `bar_empty`), so
  custom themes are ordinary values; `Theme.blood()`, `.ember()`, `.frost()`,
  `.ghost()`, `.plasma()`, `.toxin()`, `catalog_themes()`, `find_theme(id)`,
  `Theme.ramp`, `Theme.label`, `Theme.bar_fill`, `Theme.palette_hex`,
  `Theme.preview`.
- Pure parsers in `parse.blood`: `parse_os_release`, `parse_cpuinfo`,
  `parse_meminfo`, `parse_loadavg`, `parse_temp_c`, `parse_fib_trie`,
  `parse_ipv6_table`, `parse_dpkg_count`, `parse_apk_count`, `format_uptime`,
  `format_size`, and friends — all testable without touching the host.
- `logo.blood`: `catalog()`, `find(id)`, `canonical_id(raw)`,
  `resolve_for_distro(distro, id_like)`.
- `layout.blood`: grapheme-aware `display_width`, `wrap_text`, `hard_split`,
  `pad_left`.

Depend on the workspace from another Blood package with a local path, or pin
a Git tag once released:

```blood
// package.blood of your own program
deps: [
    Dep { name: "bloodfetch", source: .Path { path: "../bloodfetch" }, caps: [] }
]
```

To use the live Linux probes too, add the probe member with its capabilities:
`Dep { name: "bloodfetch.probe", source: .Path { path: "../bloodfetch/probe" }, caps: [.Env, .Fs, .Process, .Stdio], allow_ffi: true }`.

## Project layout

```
workspace.blood             members: ".", "probe", "cmd/bloodfetch-cli"
package.blood               root library `bloodfetch` (caps: [], version 0.2.0)
lib.blood                   package docs + VERSION
model.blood                 Fetch, Battery, Fetch.empty()
parse.blood                 pure parsers/formatters (/proc formats, sizes, IPs, OS, CPU)
layout.blood                grapheme-aware width, wrapping, padding
theme.blood                 Rgb, ColorPlan, Theme, curated themes, SGR, palette
logo.blood                  logo registry, aliases, auto-resolution, ASCII art
render.blood                RenderOpts, Row, build_rows, render_fetch, resolve_logo
*_tests.blood               core unit/integration tests
probe/                      `bloodfetch.probe` Linux host adapter
  package.blood
  host.blood                HostSys FFI (statvfs, ioctl) + safe wrappers
  collect.blood             /proc, /sys, env, helpers -> Fetch
  term.blood                terminal width + color plan
  *_tests.blood
cmd/bloodfetch-cli/         `bloodfetch-cli` thin executable
  package.blood
  cli.blood                 @derive(cli.Command), Options/Cli, parse_args, catalogs
  main.blood                entry point and output policy
  cli_tests.blood
AGENTS.md                   agent/contributor orientation
CHANGELOG.md                version history
```

## Development

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood check
blood test
blood lint
blood build bloodfetch_cli.main --release -o bloodfetch
```

63 tests cover parsing edge cases, size/unit formatting, CPU case cleanup,
logo catalog/alias resolution, theme ramps/aliases/hex/previews, width
invariants across 20–120 columns for every layout mode, ANSI/truecolor/256
output, CLI validation via the derived parser, JSON serialisation, and live
probes of the current host from both the pure and probe sides.

## Caveats

- **Linux-first.** Core probes read `/proc` and `/sys`; the release matrix
  ships Linux musl binaries only. macOS/BSD are not supported yet.
- GPU names are generic for real hardware (`NVIDIA GPU`, `AMD GPU`, `Intel
  GPU`) except NVIDIA, where the model is read from
  `/proc/driver/nvidia/gpus/*/information`; virtual GPUs are named by
  PCI/driver heuristic.
- Temperature is the first plausible hwmon `temp1_input` or thermal-zone
  reading in 1–150 °C, and is omitted on hosts without exposed sensors.
- Package counts reflect the first package manager found (dpkg → pacman → apk
  → rpm). Flatpak/Snap/Nix counts are not included.
- Shell version detection runs `<shell> --version`; unavailable or slow shells
  fall back to the shell name only.
- Release binaries are built for Linux only. The release workflow starts
  manually (`workflow_dispatch`): bump `version` in `package.blood` (and the
  `VERSION` constant in `lib.blood`), run it, and it publishes `vX.Y.Z` with
  static musl binaries and checksums.

## License

MIT
