#!/usr/bin/env bash
# Compile the read-only state probe without touching the existing DROID build.
set -euo pipefail
cd "$(dirname "$0")/.."
./install.sh --check
source .local/settings.sh
lib="$DROID_ROOT/droid/fairo/polymetis/polymetis/src/clients/franka_panda_client/third_party/libfranka"
g++ -std=c++17 -I"$lib/include" -I"$lib/common/include" control/sample.cpp -L"$lib/build" -Wl,-rpath-link,"$CONDA_ROOT/envs/polymetis-local/lib" -lfranka -o control/sample
