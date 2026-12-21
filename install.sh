#!/usr/bin/env bash
# No arguments preserves local configuration mode for existing installations.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
case "${1:-}" in
    ""|--check) exec /usr/bin/python3 -B setup/configure.py "$@" ;;
    --plan|--full|--rt|--network) exec bash setup/bootstrap.sh "$@" ;;
    *) echo 'Usage: ./install.sh [--check | --plan | --full | --rt | --network INTERFACE]' >&2; exit 2 ;;
esac
