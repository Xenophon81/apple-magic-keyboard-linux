#!/usr/bin/env bash
# Classify the transport and Apple IDs independently of printed key legends.
# Only a verified USB ID may offer a configurable profile.
identify_profile() {
  local transport=$1 vendor=$2 product=$3 name=$4
  if [[ $vendor != 05ac ]]; then
    echo unknown
  elif [[ $transport == usb && $product == 026c ]]; then
    echo a1843-iso-en
  elif [[ ${name,,} == *keyboard* ]]; then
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
