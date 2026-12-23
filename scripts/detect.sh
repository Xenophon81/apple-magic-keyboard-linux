#!/usr/bin/env bash
os_file=/etc/os-release
input_dir=/sys/class/input
usb_dir=/sys/bus/usb/devices
params=/sys/module/hid_apple/parameters
modprobe_dir=/etc/modprobe.d
conf=$modprobe_dir/apple-magic-keyboard.conf
schema=org.gnome.desktop.input-sources
state=${XDG_STATE_HOME:-${HOME:?}/.local/state}/apple-magic-keyboard
backup=$state/original

have() { command -v "$1" >/dev/null; }

# os-release is data. Read just the simple IDs, without sourcing it.
read_environment() {
  os=unknown release=unknown
  local key value
  if [[ -r $os_file ]]; then
    while IFS='=' read -r key value; do
      value=${value#\"}
      value=${value%\"}
      [[ $value =~ ^[a-zA-Z0-9._-]+$ ]] || continue
      case $key in
        ID) os=$value ;;
        VERSION_ID) release=$value ;;
      esac
    done <"$os_file"
  fi
  desktop=${XDG_CURRENT_DESKTOP:-unknown}
  session=${XDG_SESSION_TYPE:-unknown}
  gnome=false
  if [[ :$desktop: == *:GNOME:* && -n ${DBUS_SESSION_BUS_ADDRESS:-} ]]; then gnome=true; fi
}

# Use numeric IDs for profile eligibility. Never print device names or addresses.
scan_keyboards() {
  local dev bus vendor product name candidate
  a1843=false
  local generic=false
  for dev in "$usb_dir"/*; do
    [[ -r $dev/idVendor && -r $dev/idProduct ]] || continue
    vendor=$(<"$dev/idVendor") || continue
    product=$(<"$dev/idProduct") || continue
    name=''
    if [[ -r $dev/product ]]; then name=$(<"$dev/product") || continue; fi
    candidate=$(identify_profile usb "${vendor,,}" "${product,,}" "$name")
    case $candidate in
      a1843-iso-en)
        echo 'USB: Apple Magic Keyboard with Numeric Keypad (A1843 candidate, 05ac:026c)'
        echo 'Check the key legends before choosing a1843-iso-en.'
        a1843=true
        ;;
      generic)
        echo 'USB: generic Apple keyboard (detection only)'
        generic=true
        ;;
    esac
  done
  pairing_status
  if $bt_a1843; then
    echo 'Bluetooth: Apple Magic Keyboard with Numeric Keypad (A1843 candidate, 004c:026c)'
    a1843=true
    return
  fi
  for dev in "$input_dir"/input*; do
    [[ -r $dev/id/bustype && -r $dev/id/vendor && -r $dev/name ]] || continue
    bus=$(<"$dev/id/bustype") || continue
    vendor=$(<"$dev/id/vendor") || continue
    name=$(<"$dev/name") || continue
    [[ $bus == 0005 ]] || continue
    [[ $(identify_profile bluetooth "${vendor,,}" '' "$name") == generic ]] || continue
    echo 'Bluetooth: Apple keyboard (generic detection only)'
    generic=true
    break
  done
  if ! $a1843 && ! $generic; then echo 'No supported keyboard identified on USB or Bluetooth input.'; fi
}

detect() {
  printf 'OS: %s %s | kernel: %s | desktop: %q | session: %q\n' "$os" "$release" "$(uname -r)" "$desktop" "$session"
  scan_keyboards
  local key value names=''
  if have modinfo; then names=$(modinfo -F parm hid_apple 2>/dev/null || true); fi
  for key in iso_layout fnmode; do
    value=unavailable
    if [[ -r $params/$key ]]; then
      value=$(<"$params/$key")
    elif grep -q "^$key:" <<<"$names"; then
      value='available (not loaded)'
    fi
    printf 'hid_apple %s: %s\n' "$key" "$value"
  done
}

pairing_status() {
  local devices info kind addr name found=false connected
  local modalias candidate
  bt_a1843=false
  if ! have bluetoothctl || ! devices=$(timeout 6 bluetoothctl devices Paired 2>/dev/null); then
    echo 'Pairing check unavailable. Check BlueZ and your Bluetooth adapter.'
    return
  fi
  while read -r kind addr name; do
    [[ $kind == Device && $addr =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || continue
    if ! info=$(timeout 6 bluetoothctl info "$addr" 2>/dev/null); then continue; fi
    grep -Eq '^[[:space:]]*Paired: yes[[:space:]]*$' <<<"$info" || continue
    candidate=unknown
    modalias=$(awk 'tolower($1)=="modalias:" && NF==2 {print tolower($2)}' <<<"$info")
    if [[ $modalias =~ ^bluetooth:v([[:xdigit:]]{4})p([[:xdigit:]]{4})d[[:xdigit:]]{4}$ ]]; then
      candidate=$(identify_profile bluetooth "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "$name")
    fi
    [[ $candidate == a1843-iso-en || ${name,,} == *"magic keyboard"* || ${name,,} == *apple*keyboard* ]] || continue
    connected=unknown
    if grep -Eq '^[[:space:]]*Connected: yes[[:space:]]*$' <<<"$info"; then connected=yes; fi
    if grep -Eq '^[[:space:]]*Connected: no[[:space:]]*$' <<<"$info"; then connected=no; fi
    if [[ $connected == yes && $candidate == a1843-iso-en ]]; then bt_a1843=true; fi
    printf 'Bluetooth keyboard candidate: paired (connected: %s)\n' "$connected"
    found=true
  done <<<"$devices"
  if ! $found; then echo 'No paired Apple keyboard verified.'; fi
}

battery() {
  local data
  if have upower && data=$(timeout 6 upower -d 2>/dev/null); then
    if awk '
      /^Device:/ { keyboard=0 }
      /model:/ && tolower($0) ~ /magic keyboard|apple.*keyboard/ { keyboard=1 }
      keyboard && $1=="percentage:" && $2 ~ /^[0-9]+([.][0-9]+)?%$/ && $2+0<=100 {
        print "Keyboard battery: " $2; found=1; keyboard=0
      }
      END {exit !found}' <<<"$data"; then return; fi
  fi
  echo 'Keyboard battery unavailable (check UPower and the connection).'
}

status() {
  detect
  local key value
  if $gnome && have gsettings; then
    for key in sources xkb-options; do
      if value=$(gsettings get "$schema" "$key" 2>/dev/null); then
        printf 'GNOME %s: %s\n' "$key" "$value"
      else
        printf 'GNOME %s unavailable.\n' "$key"
      fi
    done
  else
    echo 'GNOME settings unavailable.'
  fi
  if [[ -e $conf || -L $conf ]]; then echo 'Driver drop-in present.'; else echo 'No driver drop-in.'; fi
  if [[ -f $backup ]]; then echo 'Original backup present.'; fi
  if [[ -e $state/pending ]]; then echo 'Initramfs update pending. Retry the last command.'; fi
  battery
}

confirm() {
  local reply
  read -r -p "$1 [y/N] " reply || die 'Confirmation required.'
  [[ $reply == y || $reply == Y ]] || die 'Cancelled.'
}

bluetooth() {
  pairing_status
  echo 'Keep a cable handy. Disconnect USB, then switch the keyboard off and on.'
  echo 'Select only your keyboard in Settings. Verify the prompt, type its code on the keyboard and press Enter.'
  echo 'After pairing, run status. Reconnect USB if needed.'
  if $dry_run; then
    echo 'Dry run: would offer to open GNOME Bluetooth Settings.'
    return
  fi
  if $gnome && have gnome-control-center; then
    confirm 'Open Bluetooth Settings?'
    gnome-control-center bluetooth || die 'Open Bluetooth Settings manually.'
  else
    echo 'Open your desktop Bluetooth panel manually.'
  fi
}
