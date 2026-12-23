#!/usr/bin/env bash
# Classify the transport and Apple IDs independently of printed key legends.
# USB and Bluetooth use different vendor IDs.
identify_profile() {
  local transport=$1 vendor=$2 product=$3 name=$4
  if [[ $transport:$vendor:$product == usb:05ac:026c || $transport:$vendor:$product == bluetooth:004c:026c ]]; then
    echo a1843-iso-en
  elif [[ $vendor == 05ac && ${name,,} == *keyboard* ]]; then
    echo generic
  else
    echo unknown
  fi
}

# Geometry describes the physical keys. Layout and variant describe XKB.
load_profile() {
  case $1 in
    a1843-iso-en)
      geometry=ISO
      language='International English'
      layout=us
      variant=mac
      required_options=(lv3:ralt_switch eurosign:2)
      target_iso=0
      target_fn=3
      ;;
    *) die 'Generic Apple keyboards support detection only.' ;;
  esac
}
