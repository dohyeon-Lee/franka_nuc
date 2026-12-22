# NUC server reference

The repository root contains `start_server.sh` and `control/`. The default installation directory is `~/dohyeon/franka_nuc/` on the NUC. Do not run this server on the workstation. A new NUC also needs a real-time kernel, DROID, a Polymetis build, libfranka, and a configured Robotiq serial device.

## Files

| File | Purpose |
|---|---|
| `start_server.sh` | Checks the foreground terminal and gripper readiness, then starts ZeroRPC |
| `control/run_server.py` | Configures the server and handles shutdown |
| `control/controller_owner.py`, `controller_session.py` | Manage the session and monitor and stop child processes |
| `control/controller_env.sh` | Checks the Conda environment and Git repository shared by both launchers |
| `control/launch_robot.sh`, `launch_gripper.sh` | Internal launchers. Never run them separately |
| `control/gain_defaults.py`, `franka_adapter.py` | Initialize controllers and provide the robot API |
| `control/gripper_startup.py` | Identifies the USB device, checks its state, and requests on-site approval before initialization |
| `control/preflight.py`, `sample.cpp` | Read state and check joint limits |
| `control/tests/` | Mock tests and environment-specific diagnostics |

## Versions on the existing NUC

- DROID commit `33ae6a67274f36d2e29525b86f23a56616ef43a7`
- Fairo commit `0a01a7fa7a7c65b2f9a3aebf5e79040940daf9d2`
- libfranka tag `0.14.2`, commit `c1b576133b16698e7630cd804a7ecca7fd518277`. CMake and the shared library report `0.14.1` at this commit.
- Python 3.8 in `polymetis-local`. The session monitor uses the NUC's system Python.
- `patches/fairo.patch` changes seven tracked Polymetis files in Fairo. It excludes submodules, binaries, environments, and private machine settings. A fresh `--full` installation applies it after review. Check the robot IP and device settings before applying it, then rebuild the C++ code. Do not apply it twice.

## Offline checks

Run these unit tests on the NUC. They do not open hardware devices.

```bash
cd ~/dohyeon/franka_nuc/control
~/miniconda3/envs/polymetis-local/bin/python -B -m unittest discover -s tests -p 'test_*.py'
```

The state reader `control/sample` is a local build artifact. To rebuild it against the existing NUC's libfranka build, stop the server first. These commands only compile the reader.

```bash
cd ~/dohyeon/franka_nuc/control
lib="$HOME/droid/droid/fairo/polymetis/polymetis/src/clients/franka_panda_client/third_party/libfranka"
g++ -std=c++17 -I"$lib/include" -I"$lib/common/include" sample.cpp -L"$lib/build" -lfranka -o sample
```

## Operating notes

- The current home directory is `/home/droid`. On a new NUC, check paths, SSH aliases, terminal access to sudo, USB device IDs, and network addresses.
- Start and stop the server manually in the NUC terminal. Pressing **Ctrl+C** on the workstation alone leaves the NUC server running.
- For controller failures, find the first error and its timestamp in the latest `~/dohyeon/franka_nuc/control/logs/controllers-*.log`. Resolve the cause before restarting.
- The repository includes no deployment script that automatically starts or stops the hardware.
