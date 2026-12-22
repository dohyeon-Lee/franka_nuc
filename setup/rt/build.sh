#!/usr/bin/env bash
# Compile as the login user. No bootloader, signing, enrollment or reboot here.
set -euo pipefail
here=$(realpath "$(dirname "$0")")
directory="$HOME/rt-kernel"
release=7.0.14-droid-rt
pkg=linux-hwe-7.0_7.0.0-44.44~24.04.1
mkdir -p "$directory"
cd "$directory"
if ! sha256sum --check --status "$here/SHA256SUMS" 2>/dev/null; then
    echo 'Fetching pinned Ubuntu source. If unavailable, restore the three files listed in setup/rt/SHA256SUMS.'
    apt-get source --download-only linux-hwe-7.0=7.0.0-44.44~24.04.1
fi
sha256sum --check "$here/SHA256SUMS"
sudo apt-get update
sudo apt-get install build-essential gcc-13 dpkg-dev bc flex bison libssl-dev libelf-dev pahole zstd cpio rsync kmod libncurses-dev libdw-dev python3 sbsigntool mokutil
if [[ ! -d $release ]]; then
    tmp=$(mktemp -d "$directory/source.XXXXXXXX")
    dpkg-source -x "$pkg.dsc" "$tmp/linux"
    cp "$here/config-$release" "$tmp/linux/.config"
    sha256sum "$here/config-$release" | cut -d' ' -f1 > "$tmp/linux/.lab-input"
    mv -T "$tmp/linux" "$release"
fi
cd "$release"
[[ $(cat .lab-input) == "$(sha256sum "$here/config-$release" | cut -d' ' -f1)" ]] || exit 1
export CC=gcc-13
export LOCALVERSION=''
make olddefconfig
make syncconfig
grep -E '^(CONFIG_[a-zA-Z0-9_]+=|# CONFIG_[a-zA-Z0-9_]+ is not set$)' .config > .lab-resolved
diff -u "$here/config-$release" .lab-resolved
grep -qx 'CONFIG_PREEMPT_RT=y' .config
grep -qx 'CONFIG_HZ_1000=y' .config
[[ $(make -s kernelrelease) == "$release" ]] || { echo 'Unexpected kernel release'; exit 1; }
make -j"${JOBS:-2}" bzImage modules
echo "Build complete in $PWD. Follow docs/rt.md for local signing and installation."
