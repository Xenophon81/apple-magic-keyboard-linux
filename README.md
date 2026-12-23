# Apple Magic Keyboard Linux

Get the expected symbols and media keys on an **Apple Magic Keyboard
with Numeric Keypad (A1843, International English ISO)** on Ubuntu GNOME.
Check the connection and battery, preview changes and restore your original
settings. The utility runs when you open it and installs no background service.

**v0.1.0 · [MIT](LICENSE)**

## Quick start

1. Download the source archive from GitHub Releases, extract it
   and open a terminal in the extracted folder.
2. Connect your keyboard by USB or pair it in Bluetooth Settings and make
   sure it is connected.
3. Check what the utility detects and preview the changes as your normal user.

```bash
./magic-keyboard detect
./magic-keyboard status
./magic-keyboard configure --dry-run
```

Read the preview and verify the model, physical keys and printed symbols.
If they match, run `./magic-keyboard configure` and follow the prompt.
Select **English (Macintosh)** in GNOME's input source menu afterwards.
Keep the cable available while testing.

> **Scope of changes**
> Driver parameters apply to every device handled by `hid_apple` on this
> machine. XKB options apply across your GNOME input sources. Check the
> effect on any other keyboards and users before applying the profile.

## Supported hardware and compatibility

| Hardware or environment | Evidence | CLI behavior |
| --- | --- | --- |
| A1843, numeric keypad, International English ISO, USB `05ac:026c` | Original settings tested on one unit | Offers `a1843-iso-en` with user confirmation |
| Same unit over Bluetooth | Pairing, connection and 100% battery reading verified | Setup available when connected and identified. New setup path tested with simulated devices only |
| Ubuntu 24.04 LTS, GNOME, X11, kernel `7.0.0-56-generic` | Original test environment | Configuration target |
| Other kernels on that desktop | Untested | Requires both module parameters. Check your kernel's parameter meanings |
| Other Apple keyboards or key legends | Experimental identification only | Generic detection. No settings profile |
| Wayland, other desktops or distributions | Untested | Diagnostics where available. Settings changes blocked |

The original observations cover the key mapping and function row. The
rewritten CLI has automated fixture tests. Reboot persistence and wake
behavior still need physical testing. See the [hardware notes](docs/hardware-compatibility.md).

## Requirements and installation

Use Bash 5, standard Ubuntu utilities, `flock`, `gsettings`, `modinfo`,
`sudo` and `update-initramfs`. Settings changes need a writable GNOME
session with D-Bus. Bluetooth identification uses
`bluetoothctl` (BlueZ). Battery readings use `upower`. Opening GNOME
Settings from the utility uses `gnome-control-center`.

Keep `magic-keyboard` and `scripts/` together in a trusted checkout.
If an archive lost the executable bit, run `chmod +x magic-keyboard`.
No build or system-wide executable installation is required.

For a non-interactive choice of profile, first check the preview.

```bash
./magic-keyboard install --profile a1843-iso-en --dry-run
./magic-keyboard install --profile a1843-iso-en
```

The second command is explicit authorization to apply the profile.
Individual system operations may prompt for your sudo password.
Repeating a successful installation keeps the first backup and skips
unchanged settings. Never run the whole utility under sudo.

### Interactive configuration

Run `./magic-keyboard` in a terminal and choose **2**. Check the A1843
marking on the underside, the tall Return key, the extra key next to
left Shift and the International English legends. Answer `y` only if all
match. Pressing Enter at a confirmation cancels it. The menu also offers
diagnostics, Bluetooth guidance and restoration.

## CLI reference

| Command | Purpose |
| --- | --- |
| `help`, `--help` | Show usage |
| `version`, `--version` | Print the development version |
| `detect` | Show OS, kernel, desktop, session, keyboard candidates and driver values |
| `status` | Add GNOME settings, backup state, paired candidates and battery readings |
| `configure` | Apply the A1843 profile after confirmation |
| `install --profile a1843-iso-en` | Apply that profile with an explicit keyboard choice |
| `bluetooth` | Check known pairings and offer to open GNOME Bluetooth Settings |
| `restore` | Restore the first snapshot and archive it |
| `uninstall` | Undo installed settings using the same restore path |
| `--dry-run` | Preview an action without writing settings, creating state, using sudo or opening Settings |

Place `--dry-run` before or after a command. With no command and no
interactive terminal the default is `status`. Errors and cancellations
return a nonzero exit status. In a terminal, restore and uninstall ask for
confirmation. With redirected input, those explicit commands proceed
without a prompt.

## Keyboard layout and function keys

ISO describes the shape and placement of keys. The language mapping uses
the XKB layout `us` and variant `mac`, represented in GNOME by `us+mac`.
The utility appends this source and preserves existing sources in order.
It adds `lv3:ralt_switch` for Right Option and `eurosign:2` for the euro.
Conflicting options in those groups stop setup for review.

The profile sets `iso_layout=0` to disable the driver's extra key swap.
On the original system, `fnmode=3` selected automatic behavior. The media
keys worked directly and holding **Fn** produced standard function keys.

| Physical key or combination | Expected result on the tested unit |
| --- | --- |
| Grave key / Shift + grave key | &#96; / `~` |
| Section key / Shift + section key | § / ± |
| Shift + 2 | @ |
| Right Option + 2 | € |
| F10 / F11 / F12 | Mute / volume down / volume up |
| Fn + F10 through Fn + F12 | Standard F10 through F12 |

## USB, Bluetooth and battery

1. If your keyboard is already connected over Bluetooth and `detect` shows
   A1843, you can configure it without a cable. Check the printed keys too.
2. Run `./magic-keyboard bluetooth` to check existing pairings. For a new
   pairing, open Bluetooth Settings, disconnect USB and power-cycle the keyboard.
3. Choose your own keyboard. Verify the pairing prompt, type the displayed
   code on the keyboard and press Enter. Cancel if the device is unfamiliar.
4. Run `./magic-keyboard status`. Look for `connected: yes` and a battery
   percentage. Reconnect USB if the wireless connection fails.

For wireless setup, BlueZ must report a paired, connected keyboard with
Apple vendor ID `004C` and product ID `026C`. A name alone cannot enable
setup. Battery reporting uses the model name. Multiple keyboards may yield several anonymous readings.
An unavailable percentage means no matching UPower reading was found.

## Backup, restoration and uninstallation

Before the first change the utility stores the two GNOME lists and the
two live driver values in
`${XDG_STATE_HOME:-$HOME/.local/state}/apple-magic-keyboard/original`.
Keep that private file and use the same desktop account for restoration.
The only managed system file is
`/etc/modprobe.d/apple-magic-keyboard.conf`. Changes to it trigger
`update-initramfs -u`.

```bash
./magic-keyboard restore --dry-run
./magic-keyboard restore
```

Alternatively, run `./magic-keyboard uninstall` before removing your
checkout. Both commands remove the managed file, restore GNOME settings,
restore live values if loaded and move the backup to `restored.*/original`
in the state directory. They leave Bluetooth pairings and archived backups
intact. With no active installation they have nothing to undo.

## Troubleshooting

| Symptom | Next step |
| --- | --- |
| Keyboard not identified | Confirm it is connected in Bluetooth Settings. If the device ID is missing, try a USB data cable |
| Wrong symbols after setup | Switch to English (Macintosh) and check `status` for both options. Sign out and back in if needed |
| Unsupported session or locked GNOME key | Use the original Ubuntu GNOME X11 session. Check desktop policy with the administrator |
| Existing or changed driver file | Inspect it with the administrator. The utility refuses to adopt existing files, including those from the old personal script |
| Sources or options changed since setup | Compare `status` with the backup. Preserve later edits separately and return to the original or applied lists before retrying |
| Pending initramfs update | Resolve the reported error, then retry the previous command or restore. Keep the backup and pending marker |
| Missing battery or pairing | Check Bluetooth Settings, BlueZ and UPower. A paired keyboard may be disconnected |
| Driver lacks a parameter | Check `modinfo -F parm hid_apple` and reconnect USB. Avoid forcing an untested value |

## Known limitations

Only one physical layout has a configuration profile. The tool accepts
simple GNOME source and option IDs. It stops on unfamiliar serialized
values. GNOME may keep another source active. Settings span multiple
subsystems, so interruption can leave partial changes. See
[architecture and recovery](docs/architecture.md) for the recovery model.
Automatic wake, pairing, trusting and per-device driver overrides are
outside this milestone.

## Security and privacy

No telemetry, downloads, custom kernel modules or background service.
The utility reads Bluetooth addresses temporarily for pairing checks and
does not save or print them. Inspect diagnostics before sharing, especially
custom input source names. Never publish a backup or raw device dump.
See [SECURITY.md](SECURITY.md).

## Development and contributions

Run `./tests/check.sh` as an ordinary user with Git, ShellCheck and shfmt
available. Tests use synthetic hardware and command doubles. Read the
[testing guide](docs/testing.md) and [contribution guide](CONTRIBUTING.md)
before opening a pull request. See the [changelog](CHANGELOG.md) for release notes.

## Future improvements

Use GitHub issues and pull requests to share test results or contribute
support for other layouts, keyboard models and Linux desktops.

## License and affiliation

Released under the [MIT License](LICENSE). This independent community
project is unaffiliated with Apple Inc. Apple and Magic Keyboard are
trademarks of Apple Inc.
