# Testing guide

## Automated checks

From a Git checkout, use an ordinary unprivileged Linux account with Bash
5, Git, GNU core utilities, util-linux, grep, sed, awk, diffutils,
ShellCheck and shfmt available. The suite needs no GNOME session,
Bluetooth adapter, hardware or network connection.

```bash
./tests/check.sh
```

This runs Bash syntax checks, ShellCheck with sourced files enabled,
shfmt with two-space indentation and indented cases, a privacy scan and
the isolated CLI scenarios. To format changes locally, run
`shfmt -w -i 2 -ci magic-keyboard scripts/*.sh tests/*.sh`.

`tests/run.sh` copies the CLI to a disposable directory under `/tmp` and
rewrites system paths **only in that copy**. A clean environment supplies
an isolated home and a command allowlist. Mocks implement GNOME, BlueZ,
UPower, driver metadata, ownership reporting and a restricted simulator
for sudo. The simulator never invokes sudo. Only ordinary file operations
on fixtures stand in for system changes. A trap removes the test tree.

Scenarios cover input validation, offline tools, generic hardware, setup
gates, dry runs, merges, conflicts, locks, symlinks, repeated installs,
tampered backups, partial updates, recovery, restoration without hardware
and uninstall. A simulated success cannot validate kernel semantics,
polkit, sudo policies, the boot image or real GNOME source selection.

The privacy check scans tracked and unignored files for common address,
home path, email and serial patterns. Review staged content and author
metadata separately for names, hostnames and less structured identifiers.

## Manual hardware validation (outstanding)

Perform this separately on an authorized test machine. These steps change
real settings. Have a second input device, a USB data cable and a recovery
plan. Avoid changing shared driver settings while others use the machine.

- [ ] Record the environment, input source order, options, current driver
      values and the absence of a conflicting drop-in. Keep records private.
- [ ] Connect the exact keyboard by USB. Confirm the model and legends.
      Compare `detect` and `configure --dry-run` with the baseline.
- [ ] Use `configure`. Check the backup and select English (Macintosh).
      Verify all entries in the README key table and the numeric keypad.
- [ ] Switch back to each original layout. Verify unrelated shortcuts and
      options. Check other attached Apple keyboards for side effects.
- [ ] Repeat setup. Confirm that the snapshot and drop-in are unchanged.
- [ ] Reboot and check the active module values, input sources and keys.
- [ ] Pair manually or verify the existing pairing. Disconnect USB, check
      typing over Bluetooth and compare the reported battery with GNOME.
      With USB disconnected, verify A1843 detection and run
      `configure --dry-run` before repeating setup over Bluetooth.
- [ ] Test reconnect after power cycling. Record sleep, wake by keyboard
      and reconnect after wake as separate outcomes.
- [ ] Preview and run restore. Verify the baseline, archived backup,
      removal of the managed file and preservation of Bluetooth pairings.
      Reboot once more and verify the restored state.

Report the environment and observed outcomes, including failures and
skipped steps. Redact personal data before sharing results.
