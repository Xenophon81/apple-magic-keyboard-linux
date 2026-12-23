#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
((EUID != 0)) || {
  echo 'Run tests as an ordinary user.' >&2
  exit 1
}
root=$(mktemp -d /tmp/amk-test.XXXXXXXX)
trap 'rm -rf -- "$root"' EXIT
bin=$root/bin
cli=$root/app/magic-keyboard
state=$root/state/apple-magic-keyboard
params=$root/sys/module/hid_apple/parameters
usb=$root/sys/bus/usb/devices/mock
input=$root/sys/class/input/input0
conf=$root/etc/modprobe.d/apple-magic-keyboard.conf
mkdir -p "$bin" "$root/app/scripts" "$root/etc/modprobe.d" "$params" "$usb" "$input/id" "$root/home"
cp magic-keyboard "$cli"
cp scripts/*.sh "$root/app/scripts/"
# Redirect all system paths in a private copy. Production has no test switches.
sed -i -E "s|^([a-z_]+)=/|\\1=$root/|" "$root/app/scripts/detect.sh"
cp tests/mock.sh "$root/mock"
chmod +x "$root/mock"
for cmd in sudo gsettings modinfo update-initramfs bluetoothctl upower gnome-control-center stat; do
  ln -s "$root/mock" "$bin/$cmd"
done
for cmd in bash dirname readlink uname timeout grep awk cat cmp flock mktemp mkdir mv touch install tee ln rm; do
  ln -s "$(type -P "$cmd")" "$bin/$cmd"
done

printf 'ID=ubuntu\nVERSION_ID="24.04"\n' >"$root/etc/os-release"
echo "Private Magic Keyboard" >"$root/alias"
echo 05ac >"$usb/idVendor"
echo 026c >"$usb/idProduct"
echo 'Magic Keyboard' >"$usb/product"
echo 0005 >"$input/id/bustype"
echo 05ac >"$input/id/vendor"
echo 'Private Magic Keyboard' >"$input/name"
echo -1 >"$params/iso_layout"
echo 2 >"$params/fnmode"
printf 'iso_layout:int\nfnmode:uint\n' >"$root/parameters"
printf ' Paired: yes\n Connected: yes\n' >"$root/paired"
orig_sources="[('xkb', 'be'), ('ibus', 'example')]"
orig_options="['compose:menu', 'lv3:ralt_switch']"
echo "$orig_sources" >"$root/sources"
echo "$orig_options" >"$root/xkb-options"
address=$(printf '00:%.0s' {1..5})00
session=x11 desktop=ubuntu:GNOME bus=mock
install_cmd=(install --profile a1843-iso-en)
checks=0
fail() {
  printf 'FAIL: %s\n' "$*" >&2
  cat "$root/output" >&2
  exit 1
}
run() {
  local expected=$1 result=success
  shift
  env -i PATH="$bin" HOME="$root/home" XDG_STATE_HOME="$root/state" ROOT="$root" \
    XDG_SESSION_TYPE="$session" XDG_CURRENT_DESKTOP="$desktop" DBUS_SESSION_BUS_ADDRESS="$bus" \
    ADDRESS="$address" "$cli" "$@" >"$root/output" 2>&1 || result=failure
  [[ $result == "$expected" ]] || fail "$* returned $result"
  checks=$((checks + 1))
}
contains() { grep -Fq -- "$1" "$root/output" || fail "missing $1"; }
unchanged() { [[ ! -s $root/writes ]] || fail 'unexpected write'; }

run success help
contains 'Usage:'
run success version
contains 0.1.0
run failure unknown
run failure --dry-run --dry-run
run failure ''
run failure install
run failure --profile generic install
run failure status install
run failure install --profile
run success status
contains 'USB: Apple'
contains 'Bluetooth: Apple'
contains 'connected: yes'
contains '100%'
if grep -Fq -e "$address" -e 'Private' -e '4%' "$root/output"; then fail 'device data leaked'; fi
# Bluetooth-only A1843 with a renamed device and no USB or input fallback.
echo "Private Peripheral" >"$root/alias"
mv "$usb/idProduct" "$root/product"
mv "$input/name" "$root/name"
printf ' Paired: yes\n Connected: yes\n Modalias: bluetooth:v004Cp026Cd0206\n' >"$root/paired"
run success status
contains 'Bluetooth: Apple Magic Keyboard with Numeric Keypad (A1843'
contains '100%'
contains 'connected: yes'
if grep -Fq -e 'No supported keyboard' -e "$address" -e 'Private' "$root/output"; then fail 'Bluetooth identification'; fi
run success detect
contains 'A1843'
run success configure --dry-run
run success "${install_cmd[@]}" --dry-run
cp "$root/paired" "$root/good"
for change in 's/004C/05AC/' 's/026C/026D/' 's/Connected: yes/Connected: no/' 's/Paired: yes/Paired: no/' 's/0206/0206extra/'; do
  sed "$change" "$root/good" >"$root/paired"
  run failure configure --dry-run
done
cp "$root/good" "$root/paired"
mv "$root/product" "$usb/idProduct"
mv "$root/name" "$input/name"
run success bluetooth --dry-run
contains 'would offer'
echo ' Paired: no' >"$root/paired"
run success bluetooth <<<y
contains 'No paired'
[[ $(<"$root/writes") == panel ]]
if grep -Evq '^(devices|info)$' "$root/radio"; then fail 'Bluetooth mutation'; fi
: >"$root/writes"
touch "$root/offline"
run success status
contains 'battery unavailable'
contains 'Pairing check unavailable'
rm "$root/offline"

run success --dry-run "${install_cmd[@]}"
contains 'Dry run'
contains 'eurosign:2'
run failure configure <<<n
session=wayland
run failure "${install_cmd[@]}"
contains 'X11'
session=x11 desktop=KDE
run failure configure --dry-run
desktop=GNOME bus=''
run failure "${install_cmd[@]}"
bus=mock
echo 'ID=other' >>"$root/etc/os-release"
run failure "${install_cmd[@]}"
sed -i '$d' "$root/etc/os-release"
touch "$root/locked"
run failure "${install_cmd[@]}"
rm "$root/locked"
echo ffff >"$usb/idProduct"
run success detect
contains 'generic Apple'
run failure "${install_cmd[@]}"
echo 026c >"$usb/idProduct"
sed -i '$d' "$root/parameters"
run failure "${install_cmd[@]}"
contains 'lacks fnmode'
echo fnmode:uint >>"$root/parameters"
echo unrelated >"$conf"
run failure "${install_cmd[@]}"
[[ $(<"$conf") == unrelated ]]
rm "$conf"
ln -s "$root/sources" "$conf"
run failure "${install_cmd[@]}"
rm "$conf"
echo 'options hid-apple fnmode=1' >"$root/etc/modprobe.d/local.conf"
run failure "${install_cmd[@]}"
rm "$root/etc/modprobe.d/local.conf"
[[ ! -e $state && ! -e $conf ]]
unchanged
echo "['lv3:lalt_switch']" >"$root/xkb-options"
run failure "${install_cmd[@]}"
contains 'Conflicting'
echo "$orig_options" >"$root/xkb-options"
unchanged

exec 8<"$state"
flock -n 8
run failure "${install_cmd[@]}"
contains 'Another configuration'
exec 8<&-
ln -s "$root/sources" "$state/original"
run failure "${install_cmd[@]}"
contains 'symbolic link'
rm "$state/original"
unchanged

mv "$usb/idProduct" "$root/product"
cp "$root/good" "$root/paired"
run success configure <<<y
mv "$root/product" "$usb/idProduct"
echo ' Paired: no' >"$root/paired"
[[ $(<"$root/sources") == "[('xkb', 'be'), ('ibus', 'example'), ('xkb', 'us+mac')]" ]]
[[ $(<"$root/xkb-options") == "['compose:menu', 'lv3:ralt_switch', 'eurosign:2']" ]]
grep -qx 'options hid_apple iso_layout=0 fnmode=3' "$conf"
[[ $(<"$params/iso_layout") == 0 && $(<"$params/fnmode") == 3 ]]
[[ $(stat -c %a "$state/original") == 600 && $(stat -c %a "$state") == 700 ]]
cp "$state/original" "$root/snapshot"
: >"$root/writes"
run success "${install_cmd[@]}"
cmp "$state/original" "$root/snapshot"
run success restore --dry-run
contains "$orig_sources"
[[ -f $conf && -f $state/original ]]
echo "['compose:caps']" >"$root/xkb-options"
run failure restore
contains 'changed since'
echo "['compose:menu', 'lv3:ralt_switch', 'eurosign:2']" >"$root/xkb-options"
echo '# third-party edit' >>"$conf"
run failure uninstall
sed -i '$d' "$conf"
printf '%s\n' 'v1 a1843-iso-en' "\$(touch $root/unsafe)" "$orig_options" -1 2 >"$state/original"
run failure restore
[[ ! -e $root/unsafe ]]
cp "$root/snapshot" "$state/original"
sed -i '$s/.*/99/' "$state/original"
run failure restore
cp "$root/snapshot" "$state/original"
unchanged
touch "$root/fail-init"
run failure restore </dev/null
[[ -f $state/pending && ! -e $conf && -f $state/original ]]
rm "$root/fail-init"
run success restore </dev/null
[[ $(<"$root/sources") == "$orig_sources" && $(<"$root/xkb-options") == "$orig_options" ]]
[[ $(<"$params/iso_layout") == -1 && $(<"$params/fnmode") == 2 ]]
[[ ! -e $conf && ! -e $state/original ]]
cmp "$root/snapshot" "$state"/restored.*/original
run success uninstall </dev/null

echo '@a(ss) []' >"$root/sources"
echo '@as []' >"$root/xkb-options"
touch "$root/fail-init"
run failure "${install_cmd[@]}"
contains 'pending'
[[ -e $state/pending && -e $conf ]]
rm "$root/fail-init"
touch "$root/fail-xkb-options"
run failure "${install_cmd[@]}"
[[ ! -e $state/pending && $(<"$root/sources") == "[('xkb', 'us+mac')]" ]]
rm "$root/fail-xkb-options"
run success "${install_cmd[@]}"
[[ $(<"$root/xkb-options") == "['lv3:ralt_switch', 'eurosign:2']" ]]
rm "$params/iso_layout" "$params/fnmode" "$usb/idProduct"
run success uninstall </dev/null
[[ $(<"$root/sources") == '@a(ss) []' && $(<"$root/xkb-options") == '@as []' && ! -e $conf ]]
echo "Passed $checks isolated CLI scenarios."
