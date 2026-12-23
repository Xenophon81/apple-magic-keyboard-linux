# Hardware compatibility

## Original observations

One Apple Magic Keyboard with Numeric Keypad, model A1843, International
English ISO, was tested on Ubuntu 24.04 LTS with GNOME on X11 and kernel
`7.0.0-56-generic`. Its observed USB ID was `05ac:026c`.

| Layer | Observed working configuration |
| --- | --- |
| Geometry and language | ISO, International English |
| XKB | `us` layout, `mac` variant |
| Third level and currency | `lv3:ralt_switch`, `eurosign:2` |
| Apple HID module | `iso_layout=0` and `fnmode=3` |
| Typing | Grave, tilde, section, plus-minus and Right Option + 2 for euro |
| Top row | Media controls by default and standard function keys with Fn |
| Wireless | Bluetooth connection and UPower battery reporting |

A later physical test confirmed the pairing, connection and a 100% battery
reading. BlueZ reported `bluetooth:v004Cp026Cd0206`. The corrected
Bluetooth identification and setup path passed isolated regression tests
and still needs a hardware check. The full installation and restore cycle
still needs the [manual validation pass](testing.md). In particular,
reboot persistence, suspend and wake are open questions.

## Detection-only coverage

Other Apple keyboards may appear as generic when sysfs exposes the Apple
vendor and a recognizable keyboard name. A Bluetooth name or pairing
alone cannot establish the exact model. A shared USB ID also cannot
establish a language or physical key arrangement.

ANSI US, British ISO, Belgian AZERTY, French AZERTY, German QWERTZ and
other hardware generations have no validated profile. Wayland and other
desktop environments have no configuration backend in this milestone.

## Reporting a new keyboard

Record the printed model, geometry, key legends, USB vendor/product IDs,
transport, distribution, kernel, desktop and session. Include a small
expected/actual table for the relevant keys and identify which operations
you personally verified. Omit serial numbers, Bluetooth addresses, host
and account names, pairing codes and raw device logs.
