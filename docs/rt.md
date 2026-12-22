# Build the lab real-time kernel

Target system: Ubuntu 24.04 x86_64 with kernel `7.0.14-droid-rt`. The existing NUC uses Secure Boot. Follow these steps only on a new NUC. Keep the current kernel and its boot entry available for recovery. Never copy the existing NUC's private key.

## Prepare the source and build

Place the supplied `Franka_RT_source.tar` in the new NUC's home directory. It contains the public Ubuntu `linux-hwe-7.0` source, Ubuntu changes, and the signed source package description. Run these commands from the repository root.

```bash
mkdir -p ~/rt-kernel
tar -xf ~/Franka_RT_source.tar -C ~/rt-kernel
./install.sh --rt-lab
```

You can also enter `lab` at the kernel prompt during a full installation. If the source files are missing, the installer requests version `7.0.0-44.44~24.04.1` with `apt-get source`. This requires enabled `deb-src` entries and an available copy of that version. All three SHA-256 checks must pass before extraction. To verify the package signature, use a trusted Ubuntu distribution key. Checksums alone do not establish who published the files.

The script regenerates the configuration with tools including `gcc-13` and `pahole 1.25`, then compares it with 11,069 saved settings. If they differ, check the source and tool versions first. To resume an interrupted build, run the same command again. Automation ends after building the kernel image and modules.

## Sign and install on site

Use a key and certificate enrolled on the new NUC for **kernel image signing**. A module-only key will not work. See the Ubuntu guides to [Secure Boot](https://documentation.ubuntu.com/security/security-features/platform-protections/secure-boot/) and [building a kernel](https://documentation.ubuntu.com/kteam-docs/public/how-to/build-kernel.html). If no suitable key is enrolled, stop and ask the administrator to enroll one. Keep private keys outside the repository and Git bundles.

First confirm that you have local console access and can boot the existing kernel for recovery. Verify any required external modules and their signatures separately. The example assumes that `KEY` points to the local signing private key and `CERT` points to its PEM certificate.

```bash
cd ~/rt-kernel/7.0.14-droid-rt
mokutil --sb-state
sbsign --key "$KEY" --cert "$CERT" --output bzImage.signed arch/x86/boot/bzImage
sbverify --cert "$CERT" bzImage.signed
```

Proceed only after verifying the signature and confirming that this machine trusts the signing key. Do not overwrite an installed kernel of the same version.

```bash
(
  set -e
  release=7.0.14-droid-rt
  test "$(make -s kernelrelease)" = "$release"
  test ! -e "/boot/vmlinuz-$release"
  test ! -e "/lib/modules/$release"
  sbverify --cert "$CERT" bzImage.signed
  sudo make modules_install
  sudo install -m 0600 bzImage.signed "/boot/vmlinuz-$release"
  sudo install -m 0600 System.map "/boot/System.map-$release"
  sudo install -m 0644 .config "/boot/config-$release"
  sudo update-initramfs -c -k "$release"
  sudo update-grub
)
```

Reboot manually and select the new kernel in GRUB. If it fails to boot, return to the previous kernel. After booting, confirm that `uname -r` prints `7.0.14-droid-rt` and `cat /sys/kernel/realtime` prints `1`. Run `./check_setup.sh` from the repository root. Build timestamps, signatures, and binaries may differ even with identical settings.
