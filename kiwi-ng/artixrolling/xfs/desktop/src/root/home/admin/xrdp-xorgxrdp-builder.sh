#!/bin/sh
set -e

# ------------------------------------------------------------
#  Build xrdp xorgxrdp with Arch
#  Eventually the packages will fail due to Arch's rolling nature, 
#  so rebuild & republish
#  sudo pacman -Syu gcc make debugedit fakeroot patch autoconf automake pkg-config
# ------------------------------------------------------------
gpg --keyserver keys.gnupg.net --recv-keys 03993B4065E7193B
for pkg in xrdp xorgxrdp; do
    if [ ! -e "${pkg}" ]
    then
        git clone https://aur.archlinux.org/${pkg}.git
    fi
    cd "${pkg}"
    makepkg -si --noconfirm
    for pkgtarzst in *.pkg.tar.zst
    do
      [ -e "${pkgtarzst}" ] || continue;
      sha256sum "${pkgtarzst}" > "${pkgtarzst}.sha256sum.txt";
    done
    cd ..
done
