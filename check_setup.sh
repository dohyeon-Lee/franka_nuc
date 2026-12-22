#!/usr/bin/env bash
/usr/bin/python3 "$(dirname "$0")/setup/prepare_droid.py" --check || exit 1
# Read-only local diagnostics. Never open the serial port or contact the robot.
set -eo pipefail
cd "$(dirname "$0")"
./install.sh --check
source .local/settings.sh
source setup/versions.sh
errors=0
check() {
    local label=$1
    shift
    if "$@"; then echo "[OK] $label"; else echo "[FAIL] $label"; errors=$((errors+1)); fi
}
revision() { [[ $(git -C "$1" rev-parse HEAD 2>/dev/null) == "$2" ]]; }
fairo="$DROID_ROOT/droid/fairo"
poly="$fairo/polymetis/polymetis"
lib="$poly/src/clients/franka_panda_client/third_party/libfranka"
env_dir="$CONDA_ROOT/envs/polymetis-local"
check 'NUC login' test "$(id -un)" = "$NUC_USER"
check 'RT kernel' test "$(cat /sys/kernel/realtime 2>/dev/null || :)" = 1
echo "Kernel $(uname -r), CPU0 governor $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo unknown)"
check 'dialout membership' grep -qw dialout <<<"$(id -nG)"
check DROID revision "$DROID_ROOT" "$DROID_REV"
check Fairo revision "$fairo" "$FAIRO_REV"
check libfranka revision "$lib" "$FRANKA_REV"
check common revision "$lib/common" "$COMMON_REV"
check 'Polymetis Python' test -x "$env_dir/bin/python"
for f in "$env_dir/bin/launch_robot.py" "$env_dir/bin/launch_gripper.py" "$poly/build/run_server" "$poly/build/franka_panda_client" control/sample; do
    check "$(basename "$f")" test -x "$f"
done
check 'libfranka shared library' test -f "$lib/build/libfranka.so"
check 'Lab patch and C2 IP' /usr/bin/python3 -B setup/apply_lab.py --check
check 'LAN and USB mapping' /usr/bin/python3 -B - <<'PY'
import json, subprocess, sys
from pathlib import Path
from control.local_settings import NUC_IP, FRANKA_IP, USB_ID, USB_PORT
route = json.loads(subprocess.check_output(['ip','-j','route','get',FRANKA_IP]))[0]
print('C2 route', route.get('dev'), route.get('prefsrc'))
if route.get('prefsrc') != NUC_IP or route.get('gateway'):
    sys.exit('Check the NUC address and direct LAN route to C2')
if not Path(USB_ID).exists() or Path(USB_ID).resolve() != Path(USB_PORT):
    sys.exit('Check Robotiq USB adapter mapping')
PY
if [[ -x "$env_dir/bin/python" ]]; then
    source "$CONDA_ROOT/etc/profile.d/conda.sh"
    conda activate "$env_dir"
    check 'Python imports' python -B -c 'import torch, zerorpc, grpc, pymodbus.client.sync, polymetis, polymetis_pb2, droid.robot_ik.robot_ik_solver'
fi
echo "$errors local checks failed. No hardware commands were sent."
(( errors == 0 ))
