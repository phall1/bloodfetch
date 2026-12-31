This is a Blood workspace (`workspace.blood` lists member packages).

- Root package `bloodfetch`: pure library (`caps: []`, no FFI, no host access).
- `probe` (`bloodfetch.probe`): Linux host adapter; all `/proc`, `/sys`, env, process and FFI code.
- `cmd/bloodfetch-cli` (`bloodfetch-cli`): executable frontend; depends on both.

Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and
`blood guide list` for all topics. Run `blood check`, `blood test`, and `blood lint` after edits.
Build the executable with `blood build bloodfetch_cli.main --release -o bloodfetch`.
