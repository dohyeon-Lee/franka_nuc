#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")/.."
source .local/settings.sh
[[ $CONDA_PREFIX == "$CONDA_ROOT/envs/polymetis-local" ]] || exit 1
poly="$DROID_ROOT/droid/fairo/polymetis/polymetis"
lib="$poly/src/clients/franka_panda_client/third_party/libfranka"
export CMAKE_PREFIX_PATH="$CONDA_PREFIX"
export CMAKE_BUILD_PARALLEL_LEVEL="${JOBS:-2}"
cmake -S "$lib" -B "$lib/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_DOCUMENTATION=OFF
cmake --build "$lib/build"
cmake -S "$poly" -B "$poly/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_FRANKA=ON -DFranka_DIR="$lib/build" -DBUILD_ALLEGRO=OFF -DBUILD_DOCS=OFF -DBUILD_TESTS=OFF
cmake --build "$poly/build"
python -m pip install --no-deps --no-build-isolation -e "$DROID_ROOT" -e "$poly"
g++ -std=c++17 -I"$lib/include" -I"$lib/common/include" control/sample.cpp -L"$lib/build" -Wl,-rpath-link,"$CONDA_PREFIX/lib" -lfranka -o control/sample
