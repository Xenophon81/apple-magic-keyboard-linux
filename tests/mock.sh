#!/usr/bin/env bash
# Executed only through the temporary PATH in run.sh.
set -euo pipefail
[[ $ROOT == /tmp/amk-test.???????? && -d $ROOT ]] || exit 99
command_name=${0##*/}
case $command_name in
  gsettings)
    [[ $2 == org.gnome.desktop.input-sources && ($3 == sources || $3 == xkb-options) ]]
    case $1 in
      writable) if [[ -f $ROOT/locked ]]; then echo false; else echo true; fi ;;
      get) cat "$ROOT/$3" ;;
      set)
        echo "set $3" >>"$ROOT/writes"
        [[ ! -f $ROOT/fail-$3 ]]
        printf '%s\n' "$4" >"$ROOT/$3"
        ;;
      *) exit 99 ;;
    esac
    ;;
  modinfo)
    [[ $* == '-F parm hid_apple' ]]
    cat "$ROOT/parameters"
    ;;
  stat)
    if [[ $2 == '%u:%a' ]]; then
      echo 0:755
    elif [[ $2 == '%u:%a:%h' ]]; then
      /usr/bin/stat -c '0:%a:%h' "$3"
    else
      /usr/bin/stat "$@"
    fi
    ;;
  sudo)
    echo "sudo $1" >>"$ROOT/writes"
    # Allow only the specific operations on fixtures below. Never invoke sudo.
    if [[ $1 == -v ]]; then exit 0; fi
    if [[ $1 == -n ]]; then shift; fi
    dest=${!#}
    case $1 in
      mktemp) [[ $dest == "$ROOT/etc/modprobe.d/.amk.XXXXXXXX" ]] ;;
      install) [[ $dest == "$ROOT/etc/modprobe.d/.amk."???????? && $4 == /dev/stdin ]] ;;
      ln) [[ $dest == "$ROOT/etc/modprobe.d/apple-magic-keyboard.conf" && $4 == "$ROOT/etc/modprobe.d/.amk."???????? ]] ;;
      rm) [[ $dest == "$ROOT/etc/modprobe.d/"* && $# == 3 ]] ;;
      tee) [[ $dest == "$ROOT/sys/module/hid_apple/parameters/"* && $# == 2 ]] ;;
      update-initramfs)
        [[ $* == 'update-initramfs -u' && ! -f $ROOT/fail-init ]]
        exit 0
        ;;
      *) exit 99 ;;
    esac
    [[ $dest != *..* ]]
    "$@"
    ;;
  update-initramfs) exit 99 ;;
  bluetoothctl)
    echo "$1" >>"$ROOT/radio"
    [[ ! -f $ROOT/offline ]]
    case $* in
      'devices Paired')
        printf 'Device %s %s\n' "$ADDRESS" "$(<"$ROOT/alias")"
        echo 'Device invalid Other Magic Keyboard'
        ;;
      "info $ADDRESS") cat "$ROOT/paired" ;;
      *) exit 99 ;;
    esac
    ;;
  upower)
    [[ $1 == -d && ! -f $ROOT/offline ]]
    printf '%s\n' 'Device: mock' ' model: Private Magic Keyboard' ' percentage: 100%' 'Device: other' ' percentage: 4%'
    ;;
  gnome-control-center)
    [[ $* == bluetooth ]]
    echo panel >>"$ROOT/writes"
    ;;
  *) exit 99 ;;
esac
