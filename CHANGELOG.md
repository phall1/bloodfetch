# Changelog

All notable changes to `bloodfetch` are recorded here.

## 0.2.0 — 2026-12-31

### Added

- **Theme system**: six curated palettes (`blood`, `ember`, `frost`, `ghost`,
  `plasma`, `toxin`), theme aliases, `--theme <name>`, `--list-themes`, and
  pure `Theme` data/catalog/preview helpers. Every painted element (logo,
  header rule, labels, meter fills, values, dim cells) follows the chosen
  theme.
- **New readings**: load average (`/proc/loadavg`), process count (`/proc`
  numeric entries), and hardware temperature (hwmon / thermal zones), with
  matching `Fetch` fields, JSON output, rows in normal mode, pure parsers
  `parse_loadavg` / `parse_temp_c`, and live probes.
- **Reusable library architecture**: workspace split into pure root package
  `bloodfetch` (`caps: []`, no FFI), Linux host adapter `bloodfetch.probe`
  (`probe/`), and thin executable `bloodfetch-cli` (`cmd/bloodfetch-cli/`).
- **Public API seams**: `Row` + `build_rows`, `RenderOpts.theme`,
  `Theme.palette_hex`, `Theme.preview`, and documented package/library usage.
- **Idiomatic workspace files**: `workspace.blood`, package manifests per
  member, `AGENTS.md`, `CHANGELOG.md`, `.gitattributes`.
- **CLI on `std.cli`**: flags parsed via `@derive(cli.Command)` with generated
  help/version output and after-help color/examples section.

### Changed

- `--version` is sourced from `bloodfetch.VERSION`; package version is now
  `0.2.0`.
- `RenderOpts` now requires `theme`; color planning and terminal width moved
  out of the pure library into `bloodfetch.probe`.
- Release workflow and docs build the explicit CLI entry
  `bloodfetch_cli.main`.

## 0.1.0

- Initial release: Blood-red gradient logo and 20 distro logos, responsive
  side-by-side/stacked layout, truecolor and xterm-256 rendering, palette
  strip, `/proc` + `/sys` readings, `--no-logo`, `--no-color`, `--compact`,
  `--json`, `--logo`, `--list-logos`, `--width`, static Linux release builds,
  installer script.
