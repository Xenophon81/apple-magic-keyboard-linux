#!/usr/bin/env bash
# Accept the canonical gsettings representation of simple XKB and IBus IDs.
# Reject other GVariant syntax instead of attempting to interpret it.
merge_list() {
  local key=$1 original=$2 item rest pattern option entry
  local id='[A-Za-z0-9_+.:@/-]+'
  if [[ $key == sources ]]; then
    pattern="^\\('$id', '$id'\\)"
    [[ $original != '@a(ss) []' ]] || original='[]'
  else
    pattern="^'$id'"
    [[ $original != '@as []' ]] || original='[]'
  fi
  [[ $original == '['*']' ]] || die "Unexpected $key value."
  rest=${original:1:-1}
  while [[ -n $rest ]]; do
    [[ $rest =~ $pattern ]] || die "Unsupported $key syntax. Settings have been preserved."
    item=${BASH_REMATCH[0]}
    if [[ $key == xkb-options ]]; then
      for option in "${required_options[@]}"; do
        if [[ $item == "'${option%%:*}:"* && $item != "'$option'" ]]; then
          die "Conflicting ${option%%:*} option. Review GNOME Keyboard settings."
        fi
      done
    fi
    rest=${rest#"$item"}
    [[ -n $rest ]] || break
    [[ $rest == ', '?* ]] || die "Invalid $key separator."
    rest=${rest:2}
  done

  local -a additions=()
  if [[ $key == sources ]]; then
    additions=("('xkb', '$layout+$variant')")
  else
    for option in "${required_options[@]}"; do additions+=("'$option'"); done
  fi
  for entry in "${additions[@]}"; do
    [[ $original != *"$entry"* ]] || continue
    if [[ $original == '[]' ]]; then
      original="[$entry]"
    else
      original="${original%\]}, $entry]"
    fi
  done
  printf '%s\n' "$original"
}

check_platform() {
  [[ $os == ubuntu && $release == 24.04 && $session == x11 && $gnome == true ]] ||
    die 'Settings require an Ubuntu 24.04 GNOME X11 terminal with a session bus.'
  local cmd key
  for cmd in gsettings sudo update-initramfs modinfo flock; do
    have "$cmd" || die "Missing command: $cmd."
  done
  for key in sources xkb-options; do
    [[ $(gsettings writable "$schema" "$key") == true ]] || die "GNOME $key is locked or unavailable."
  done
  if ! $undo; then
    scan_keyboards
    $a1843 || die 'Connect the A1843 via USB or paired Bluetooth for setup.'
    local names
    names=$(modinfo -F parm hid_apple) || die 'Cannot inspect hid_apple.'
    for key in iso_layout fnmode; do
      grep -q "^$key:" <<<"$names" || die "Driver lacks $key."
      [[ -r $params/$key ]] || die "No live $key. Check the hid_apple driver."
    done
  fi
}

check_state() {
  [[ $state == /* && $state != *$'\n'* && ! -L $state ]] || die 'Use a private absolute state directory.'
  if [[ -e $state ]]; then
    [[ -d $state && -O $state && $(stat -c %a -- "$state") == 700 ]] || die 'State directory must be private (mode 700) and owned by you.'
  fi
  local file
  for file in "$backup" "$state/pending"; do
    [[ ! -L $file ]] || die 'Refusing a symbolic link in the state directory.'
    if [[ -e $file ]]; then
      [[ -f $file && -O $file && $(stat -c %a -- "$file") == 600 ]] || die 'Unsafe state file.'
    fi
  done
  if [[ -e $state/pending && ! -e $backup ]]; then die 'Pending update without a backup. Inspect the state directory.'; fi
}

validate_driver() {
  [[ $1 =~ ^(-1|0|1)$ && $2 =~ ^[0-4]$ ]] || die 'Unexpected hid_apple parameter value.'
}

# Derive the installed values again so a restore never discards later edits.
plan_settings() {
  current_sources=$(gsettings get "$schema" sources) || die 'Cannot read GNOME sources.'
  current_options=$(gsettings get "$schema" xkb-options) || die 'Cannot read GNOME options.'
  live_iso='' live_fn=''
  if [[ -e $params/iso_layout || -e $params/fnmode ]]; then
    live_iso=$(<"$params/iso_layout") || die 'Cannot read iso_layout.'
    live_fn=$(<"$params/fnmode") || die 'Cannot read fnmode.'
    validate_driver "$live_iso" "$live_fn"
  elif ! $undo; then
    die 'The driver is no longer loaded.'
  fi

  if [[ -f $backup ]]; then
    local -a saved
    mapfile -t saved <"$backup"
    [[ ${#saved[@]} == 5 && ${saved[0]} == 'v1 a1843-iso-en' ]] || die 'Incomplete or unknown backup.'
    old_sources=${saved[1]} old_options=${saved[2]}
    old_iso=${saved[3]} old_fn=${saved[4]}
    validate_driver "$old_iso" "$old_fn"
  else
    old_sources=$current_sources old_options=$current_options
    old_iso=$live_iso old_fn=$live_fn
  fi
  new_sources=$(merge_list sources "$old_sources")
  new_options=$(merge_list xkb-options "$old_options")
  [[ $current_sources == "$old_sources" || $current_sources == "$new_sources" ]] ||
    die 'Input sources changed since setup. Review the backup before retrying.'
  [[ $current_options == "$old_options" || $current_options == "$new_options" ]] ||
    die 'XKB options changed since setup. Review the backup before retrying.'
  if [[ -n $live_iso ]]; then
    [[ $live_iso == "$old_iso" || $live_iso == "$target_iso" ]] || die 'iso_layout changed outside this tool.'
    [[ $live_fn == "$old_fn" || $live_fn == "$target_fn" ]] || die 'fnmode changed outside this tool.'
  fi
  if $undo; then
    new_sources=$old_sources new_options=$old_options
    target_iso=$old_iso target_fn=$old_fn
  fi
}

check_conf() {
  [[ -d $modprobe_dir && ! -L $modprobe_dir && ! -L $conf &&
    $(stat -c '%u:%a' "$modprobe_dir") =~ ^0:[0-7][0145][0145]$ ]] || die 'Unsafe modprobe path.'
  if [[ -e $conf ]]; then
    if [[ ! -f $backup || ! -f $conf || $(stat -c '%u:%a:%h' "$conf") != 0:644:1 ]] ||
      ! cmp -s "$conf" <(printf '%s\n' "$driver_text"); then
      die 'Unmanaged or changed driver file. Leaving it intact.'
    fi
  fi
  if ! $undo; then
    local other
    for other in "$modprobe_dir"/*.conf; do
      [[ $other != "$conf" && -f $other ]] || continue
      [[ -r $other ]] || die 'Cannot check all modprobe files.'
      if grep -Eq '^[[:space:]]*options[[:space:]]+hid[-_]apple[[:space:]].*(iso_layout|fnmode)=' "$other"; then
        die 'Another modprobe file sets Apple keyboard options. Review it first.'
      fi
    done
  fi
}

save_backup() {
  local tmp
  tmp=$(mktemp "$state/.snapshot.XXXXXXXX")
  printf '%s\n' 'v1 a1843-iso-en' "$old_sources" "$old_options" "$old_iso" "$old_fn" >"$tmp"
  mv -T -- "$tmp" "$backup"
}

# Create in the root-owned directory, then link without replacing any destination.
create_conf() {
  local tmp
  tmp=$(sudo mktemp "$modprobe_dir/.amk.XXXXXXXX") || die 'Cannot stage driver settings.'
  [[ ${tmp%/*} == "$modprobe_dir" && ${tmp##*/} =~ ^\.amk\.[[:alnum:]]{8}$ ]] || die 'Unexpected staging path.'
  if ! printf '%s\n' "$driver_text" | sudo install -m 0644 /dev/stdin "$tmp" ||
    ! sudo ln -T -- "$tmp" "$conf"; then
    sudo rm -- "$tmp"
    die 'Cannot create driver settings. Check the destination and retry.'
  fi
  sudo rm -- "$tmp"
}

update_driver() {
  check_conf
  if $undo && [[ -f $conf ]]; then
    # Ask for credentials before the final content check.
    sudo -v || die 'Administrator access is required to remove the driver file.'
    check_conf
    touch "$state/pending"
    sudo -n rm -- "$conf" || die 'Cannot remove driver settings. Retry restore.'
  elif ! $undo && [[ ! -e $conf ]]; then
    touch "$state/pending"
    create_conf
  fi
  if [[ -f $state/pending ]]; then
    sudo update-initramfs -u || die "Initramfs update pending. Retry $action or restore."
    rm -- "$state/pending"
  fi
  if [[ -n $live_iso ]]; then
    apply_parameter iso_layout "$live_iso" "$target_iso"
    apply_parameter fnmode "$live_fn" "$target_fn"
  fi
}

apply_parameter() {
  [[ $2 != "$3" ]] || return 0
  [[ $(<"$params/$1") == "$2" ]] || die "Concurrent change to $1."
  printf '%s\n' "$3" | sudo tee "$params/$1" >/dev/null || die "Cannot set $1. Retry or restore."
  [[ $(<"$params/$1") == "$3" ]] || die "Cannot verify $1."
}

apply_key() {
  [[ $2 != "$3" ]] || return 0
  [[ $(gsettings get "$schema" "$1") == "$2" ]] || die "Concurrent GNOME change to $1."
  gsettings set "$schema" "$1" "$3" || die "Failed to write $1. Retry or restore."
  [[ $(gsettings get "$schema" "$1") == "$3" ]] || die "Failed to verify $1. Retry or restore."
}

change_settings() {
  local undo=false
  if [[ $action == restore || $action == uninstall ]]; then undo=true; fi
  local driver_text
  driver_text=$(printf '# Managed by magic-keyboard (a1843-iso-en)\noptions hid_apple iso_layout=%s fnmode=%s' "$target_iso" "$target_fn")
  check_state
  if $undo && [[ ! -f $backup ]]; then
    [[ ! -e $conf && ! -L $conf ]] || die 'Driver file present without a backup. No changes made.'
    echo 'No active installation to restore.'
    return
  fi
  check_platform
  check_conf
  echo 'Driver settings affect ALL hid_apple keyboards. GNOME options affect every input source.'
  if ! $dry_run; then
    if [[ $action == configure ]]; then
      echo "Check the model on the back and the key legends. Keep the keyboard connected."
      confirm "Set up an A1843 $language $geometry keyboard (tall Return, extra key beside left Shift)?"
    elif $undo && [[ -t 0 ]]; then
      confirm 'Restore the first snapshot and archive it?'
    fi
    mkdir -p -- "$state"
    check_state
    exec 9<"$state"
    flock -n 9 || die 'Another configuration is running.'
    check_state
    if $undo && [[ ! -f $backup ]]; then die 'Backup changed. Retry.'; fi
    check_conf
  fi
  plan_settings
  printf 'GNOME sources: %s\nXKB options: %s\n' "$new_sources" "$new_options"
  if $undo; then
    echo 'Remove managed driver settings and archive the backup.'
  else
    echo "Persist A1843 $language $geometry driver settings and keep the first backup."
  fi
  if [[ -n $live_iso ]]; then printf 'hid_apple: iso_layout=%s fnmode=%s\n' "$target_iso" "$target_fn"; fi
  if $dry_run; then
    echo 'Dry run: no changes made.'
    return
  fi

  if [[ ! -f $backup ]]; then save_backup; fi
  update_driver
  apply_key sources "$current_sources" "$new_sources"
  apply_key xkb-options "$current_options" "$new_options"
  if $undo; then
    local archive
    archive=$(mktemp -d "$state/restored.XXXXXXXX")
    mv -T -- "$backup" "$archive/original"
    echo 'Restored. Archived the original backup. Bluetooth pairings are unchanged.'
  else
    echo 'Settings applied. Select English (Macintosh) in GNOME and test the keys after reboot.'
  fi
}
