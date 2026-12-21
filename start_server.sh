#!/bin/bash
set -e
root="$(cd "$(dirname "$0")" && pwd)"
"$root/install.sh" --check
source "$root/.local/settings.sh"
source "$CONDA_ROOT/etc/profile.d/conda.sh"
conda activate polymetis-local
control="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/control" && pwd)"
cd "$DROID_ROOT/scripts/server"

case "${1:-}" in
    --check-gripper) exec python3 "$control/gripper_startup.py" ;;
    -h|--help)       exec python3 "$control/run_server.py" "$@" ;;
esac

if [[ ! -t 0 || ! -t 1 || "$(ps -o tpgid= -p $$)" != "$(ps -o pgid= -p $$)" ]]; then
    echo "Run from a foreground NUC terminal only." >&2
    exit 1
fi
sudo -v
python3 "$control/gripper_startup.py" --before-server
exec python3 "$control/run_server.py" "$@"
