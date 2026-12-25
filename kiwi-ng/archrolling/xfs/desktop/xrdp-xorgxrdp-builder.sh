#!/bin/sh

# ------------------------------------------------------------
#  Build xrdp xorgxrdp with Arch
# ------------------------------------------------------------

    for pkg in xrdp xorgxrdp; do
      git clone https://aur.archlinux.org/${pkg}.git && cd ${pkg}
      makepkg -si --noconfirm
      cd ..
    done
