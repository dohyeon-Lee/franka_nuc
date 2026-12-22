# Install Franka DROID on a new NUC

Designed for Ubuntu 24.04 x86_64. Run these commands on the NUC as a regular user with sudo access. Keep the robot server and data collection software stopped.

> Use `--full` only on a new NUC. The installer has passed offline tests. A complete installation, boot and hardware test on a fresh NUC is still pending.

## 1. Connect to the internet

Keep the internet connection active until all downloads and kernel setup are complete.

| Internet connection | Robot switch connection |
|---|---|
| Wi-Fi | Use an unused Ethernet port. |
| Ethernet | Use a second Ethernet port. |
| Only one Ethernet port and no Wi-Fi | Skip robot networking during installation. Switch cables at the NUC console after downloads finish, then run `./install.sh --network`. |

Use separate subnets for internet and robot traffic. If both use the same subnet, such as `192.168.50.0/24`, resolve the overlap before connecting both.

## 2. Clone and configure

Install Git if needed. Replace `YOUR_REPO_URL` with the lab repository URL. If you received a Git bundle instead, use `~/franka_nuc.bundle` in its place.

```bash
git clone YOUR_REPO_URL ~/franka_nuc
cd ~/franka_nuc
./install.sh --plan
./install.sh --internet
whoami
ls -l /dev/serial/by-id/
cp -n config.example.yaml config.yaml
nano config.yaml
```

Edit `config.yaml`. The `-n` option keeps an existing file unchanged. Fill in `usb_id` with the full Robotiq adapter path from `ls -l /dev/serial/by-id/`. Check `usb_port`, both IP addresses, the NUC username, and the installation paths.

Keep the template unchanged. Enter values inside the quotes. In Nano, press **Ctrl+O**, **Enter**, then **Ctrl+X** to save and exit.

| Field | What to enter |
|---|---|
| `nuc_user` | The account shown by `whoami`. |
| `nuc_ip` | The NUC address on the robot LAN. |
| `franka_ip` | The controller's C2 address in Franka Desk. Use the same address on the workstation. |
| `usb_id` | The full `/dev/serial/by-id/...` path for the Robotiq adapter. |
| `usb_port` | The device that the link points to, such as `/dev/ttyUSB0`. |
| `conda_root`, `droid_root` | Separate directories under your home folder. Defaults are `~/miniconda3` and `~/droid`. |

If several USB adapters appear, identify the one connected to the gripper. Keep passwords, private keys and Ubuntu Pro tokens out of YAML.

## 3. Install the software

Ask the equipment lead to review the [lab patch](../patches/fairo.patch) for the FR3, firmware and workspace. It changes workspace bounds, joint limits, gripper behavior and controller error handling. Confirm compatibility and review the [Miniconda terms](https://repo.anaconda.com/miniconda/) before proceeding.

```bash
./install.sh --full
```

Review the prompts and type `INSTALL` to continue. The installer uses sudo for system packages and group membership. It may install PyYAML first to validate the configuration.

The installer verifies the Miniconda download, creates `polymetis-local` from the [Conda lockfile](../setup/conda-linux-64.lock) and [pip requirements](../setup/requirements.txt), and checks out [pinned revisions](../setup/versions.sh) of DROID, Fairo and libfranka. It applies the patch with your C2 address and builds libfranka, Polymetis and `control/sample`.

## 4. Answer the post-build prompts

| Prompt | Choice | Run separately |
|---|---|---|
| SSH server | Enter `y` to enable OpenSSH and display host key fingerprints. | `./install.sh --ssh-server` |
| Real-time kernel | Enter `lab` to build the lab kernel or `pro` for an attached Ubuntu Pro subscription. | `./install.sh --rt-lab` or `./install.sh --rt` |
| Robot LAN | Enter `y`, choose the wired port and type `CREATE` after checking the address. Skip if already configured. | `./install.sh --network` |

Press Enter to defer a step. The installer leaves the new LAN profile inactive and does not reboot or start the robot server.

### Real-time kernel

If an RT kernel is already active, the installer skips this prompt. Otherwise, finish RT setup before operating the robot.

- **Lab** builds `7.0.14-droid-rt` with `PREEMPT_RT` and `HZ_1000`. Follow the [signing and installation guide](rt.md) before rebooting. Signing keys are not included.
- **Ubuntu Pro** uses the [Ubuntu real-time kernel](https://documentation.ubuntu.com/pro-client/en/latest/howtoguides/enable_realtime_kernel/). Confirm lab approval for this alternative. Performance may differ.

After changing kernels, reboot manually and confirm that `cat /sys/kernel/realtime` prints `1`.

### Robot LAN and SSH

NetworkManager needs an unused wired port on a `/24` subnet. The installer excludes Wi-Fi, virtual devices, default routes, the current SSH route and ports with IPv4 addresses. It stops if the subnet overlaps or a `franka-lan` profile already exists.

**Use the local NUC console** to check the cable, switch port and IP address. Activate the profile only if you just created it. Replace the example IP with your C2 address.

```bash
sudo nmcli connection up franka-lan
ip -br addr
ip route get 192.168.50.102
```

Check that `dev` identifies the robot port and `src` matches `nuc_ip`. For a dedicated robot port, enable automatic connection after verification with `sudo nmcli connection modify franka-lan connection.autoconnect yes`. Leave it off for a shared port.

On the **workstation**, run `./install.sh --ssh-nuc` from the configured `franka_workstation` repository. Compare the host fingerprint with the NUC console before accepting it. Enter the account password at the terminal when prompted.

## 5. Verify the installation

Full installation prepares the adapter from the pinned DROID checkout. For a new copy on an already provisioned NUC, follow [Offline checks](reference.md#offline-checks) first.

Log out and back in if the installer added you to `dialout`. On the NUC, run the following from the repository root.

```bash
./check_setup.sh
```

Resolve any failures before starting the server. This checks local software, the kernel, routing and USB mapping. It reports the CPU governor. It does not test FCI communication, safety devices, motion or gripper activation.

## Troubleshooting

- **Download failed.** Check Wi-Fi login, DNS, proxy settings and system time. Retry `./install.sh --internet`. This checks GitHub, Miniconda, Conda and PyPI. Individual packages and Ubuntu mirrors may still be unavailable.
- **Installation interrupted.** Rerun `./install.sh --full` with the same configuration. Completed package stages are skipped and CMake reuses previous builds. For low memory, use `JOBS=1 ./install.sh --full`.
- **Installer asks for RETRY.** Confirm that you have space for another copy. The installer preserves a recognized incomplete directory with an `.interrupted-<timestamp>` suffix. Inspect unexpected directories, revisions or changed inputs before continuing. Keep existing data intact.
- **Local settings changed.** Run `./install.sh` to regenerate local files or `./install.sh --check` to compare them. Neither command updates the C2 address in an existing Polymetis installation.

[Daily use](use.md) | [Build reference](reference.md)
