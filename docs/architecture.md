# Architecture

The executable loads three Bash modules from its own directory. Keep the
checkout trusted and run it as a regular user. Runtime configuration,
device names, OS metadata and backup values are always data.

| Component | Responsibility |
| --- | --- |
| `magic-keyboard` | Arguments, menu, user boundary and command dispatch |
| `scripts/profiles.sh` | Map device evidence to a candidate. Define geometry, language, XKB and driver targets |
| `scripts/detect.sh` | Paths, session checks, sysfs, BlueZ, UPower and guidance |
| `scripts/settings.sh` | Validate, plan, snapshot, apply, verify and restore |

## From device to profile

A USB or Bluetooth vendor/product pair suggests a model. The user confirms physical
geometry and language separately. The generic profile reports an Apple
keyboard based on vendor and name and has no write targets. Bluetooth
names are useful for discovering candidates but unreliable for choosing a
layout. Setup requires USB `05ac:026c` or a paired, connected device
with BlueZ modalias IDs `004c:026c`, plus explicit profile selection
or interactive confirmation.

A future profile needs evidence for the transport IDs, a separate geometry
and language choice, tested XKB and driver values, and fixtures. Update
argument selection, the setup gate and snapshot dispatch together. Keep
the decoder for older snapshots when profile defaults change.

## Configuration lifecycle

1. Check Ubuntu, GNOME, X11, D-Bus, commands and writable keys. Setup
   also requires driver metadata and readable live values.
2. Reject unsafe paths, existing unmanaged files and conflicting local
   driver options. A real operation takes an exclusive, nonblocking
   `flock` on the private state directory. Dry runs skip locks and writes.
3. Parse simple, canonical GVariant lists from `gsettings`. Preserve
   existing entries and append missing values. Reject unusual syntax or
   conflicting option groups. No shell evaluation of list contents occurs.
4. Save the original snapshot once via a temporary file and rename.
   Its five lines contain `v1 a1843-iso-en`, sources, options, `iso_layout`
   and `fnmode`. The directory uses mode 0700 and state files use 0600.
5. Mark the initramfs update pending before changing the drop-in. Stage a
   root-owned file beside the destination, then hard-link it without
   replacing existing files. Remove the staging name. On removal, check
   the managed content, owner, mode and link count again after sudo
   authentication. Clear the marker only after a successful rebuild.
6. Write changed live parameters and GNOME keys, checking each value
   before and after the operation. Only driver file operations, initramfs
   and live parameter writes use sudo. No kernel module is unloaded.
7. On restore, archive the snapshot only after success. No connected
   keyboard is required. An unloaded module has no live values to restore.

## Failure boundaries and recovery

This is a sequence of changes across independent stores. A failure stops
the sequence. Retry the same action or use restore after fixing the error.
For each setting, the current value must match the saved value or the
profile value derived from it. This allows partial retries while protecting
later edits. Preserve manual changes separately before reconciling any
differences. An absent backup cannot authorize deletion of a driver file.

The lock coordinates one account and state directory. Coordinate with
other administrators before changing shared driver settings. The conflict
check covers simple options lines under `/etc/modprobe.d`. Distribution
defaults, kernel command-line overrides and complex include or continuation
rules may require separate review. Do not edit the drop-in concurrently.

## Audit of the original script

| Finding | Design response |
| --- | --- |
| Personal attribution and a fixed wireless address | Anonymous reporting, live discovery, no identifiers in project files |
| Complete replacement of both GNOME lists | Validated merge and drift checks |
| Automatic connection to a fixed address | Read-only BlueZ queries and user-controlled pairing |
| Missing original driver values could trigger fallback defaults | Require a complete snapshot before changes |
| Checking a destination before a privileged replacement left a race | Root staging, no-replace link and strict removal checks |
| Diagnostics required a GNOME session | Independent read-only checks with optional integrations |

The new state format is independent of the legacy script. Retain any old
backup privately. If the old configuration is still active, review it and
restore it through its original trusted recovery procedure before trying
the new installer. Never remove an unfamiliar system file to pass a check.
