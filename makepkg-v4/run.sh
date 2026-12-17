#!/bin/bash

set -e

# Make a copy so we never alter the original
cp -r /pkg /tmp/pkg
cd /tmp/pkg

# Sync database
if [ -n "$SYNC_DATABASE" ]; then
    sudo pacman -Sy
fi

# Use bolted LLVM
if [ -n "$LLVM_BOLT" ]; then
    export PATH=/home/notroot/llvm/bin:${PATH}
fi

## Create packages directory
mkdir /home/notroot/packages

echo "Updating packages"

sudo pacman -Syyu --noconfirm

## Update checksums and generate .SRCINFO before building
sed -i '/^    "config"$/a\    "0001-cuxc-drc-wxx-quirk-hsync-te-initial-commit.patch"\n    "0002-macrwfuse-0040-gpio-bypass.patch"\n    "0003-macrwfuse-0042-cursor-frame-update.patch"\n    "0004-macrwfuse-0043-resume-gpio-replay.patch"' PKGBUILD
grep -q '0004-macrwfuse-0043' PKGBUILD || { echo "ERROR: patch insertion failed"; exit 1; }
# Rename package so pacman -Syu never overwrites it with the official kernel
sed -i 's/_pkgsuffix=cachyos-lto/_pkgsuffix=cachyos-matebooke/; s/_pkgsuffix=cachyos-gcc/_pkgsuffix=cachyos-matebooke/; s/_pkgsuffix=cachyos$/_pkgsuffix=cachyos-matebooke/' PKGBUILD
grep -q 'cachyos-matebooke' PKGBUILD || { echo "ERROR: pkgbase rename failed"; exit 1; }
echo "add patch successfully"
if [ -n "$CHECKSUMS" ]; then
    echo "updating checksums"
    updpkgsums
    grep -A 50 "^b2sums=" PKGBUILD
    makepkg --printsrcinfo > .SRCINFO
else
    echo "not updating checksums"
fi
# Do the actual building. Paru will fetch all dependencies for us (including
# AUR dependencies) and then build the package.
## USE PARU FOR AUR PACKAGES
if [ -n "$USE_PARU" ]; then
    paru -U --noconfirm --cleanafter
else
    makepkg -sc --skipinteg --noconfirm --log
fi

# Store the built package(s). Ensure permissions match the original PKGBUILD.
if [ -n "$EXPORT_PKG" ]; then
    sudo chown "$(stat -c '%u:%g' /pkg/PKGBUILD)" /home/notroot/packages/*
    sudo mv /home/notroot/packages/*.log /pkg || true
    sudo mv /home/notroot/packages/*pkg.tar* /pkg || true
fi

# Export .SRCINFO for built package ## Actually we dont use this feature
#if [ -n "$EXPORT_SRC" ]; then
#    makepkg --printsrcinfo > .SRCINFO
#    sudo chown "$(stat -c '%u:%g' /pkg/PKGBUILD)" ./.SRCINFO
#    sudo mv ./.SRCINFO /pkg
#fi
#rm -rf /tmp/makepkg

