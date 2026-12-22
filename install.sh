#!/usr/bin/env bash
# No arguments preserves local configuration mode for existing installations.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
case "${1:-}" in
    ""|--check) exec /usr/bin/python3 -B setup/configure.py "$@" ;;
    --internet) exec /usr/bin/python3 -B setup/network.py internet ;;
    --plan|--full|--rt|--rt-lab|--ssh-server|--network) exec bash setup/bootstrap.sh "$@" ;;
    *) echo 'Usage: ./install.sh [--check | --plan | --internet | --full | --rt | --rt-lab | --ssh-server | --network [INTERFACE]]' >&2; exit 2 ;;
esac
