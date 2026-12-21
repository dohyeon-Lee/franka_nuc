#!/usr/bin/env bash
# Check files only. No serial I/O, controller launch, or robot connections.
set -eu
cd "$(dirname "$0")"
./install.sh --check
source .local/settings.sh
[[ "$(id -un)" == "$NUC_USER" ]] || { echo "Check nuc_user" >&2; exit 1; }
[[ "$(cat /sys/kernel/realtime)" == 1 ]] || { echo "Check RT kernel" >&2; exit 1; }
test -x "$CONDA_ROOT/envs/polymetis-local/bin/python" || { echo "Missing polymetis-local" >&2; exit 1; }
test -x control/sample || { echo "Build control/sample first" >&2; exit 1; }
/usr/bin/python3 -B - <<'PY'
from pathlib import Path
import yaml
from control.local_settings import DROID_ROOT, FRANKA_IP, USB_ID, USB_PORT
cfg = Path(DROID_ROOT)/'droid/fairo/polymetis/polymetis/conf/robot_client/franka_hardware.yaml'
if yaml.safe_load(cfg.read_text())['robot_client']['executable_cfg']['robot_ip'] != FRANKA_IP:
    raise SystemExit('Check C2 IP in Polymetis and config.yaml')
if Path(USB_ID).resolve(strict=True) != Path(USB_PORT):
    raise SystemExit('Check USB adapter mapping')
print('Local NUC file checks passed. No connection test performed.')
PY
