#!/usr/bin/env bash
set -eo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
source setup/versions.sh

die() { echo "Stopped. $*" >&2; exit 1; }
if [[ $1 == --plan ]]; then
    echo "Ubuntu 24.04 x86_64, user $(id -un), kernel $(uname -r)"
    echo "Miniconda $MINICONDA"
    echo "DROID $DROID_REV / Fairo $FAIRO_REV / libfranka $FRANKA_REV"
    echo "Full setup installs apt dependencies, dialout membership, Conda packages, sources, lab patch and builds."
    echo "Connect Wi-Fi or wired internet first. Run ./install.sh --internet to check downloads."
    echo "Order: internet check, packages, build, optional RT kernel, robot LAN, manual verification."
    exit 0
fi

source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 && $(uname -m) == x86_64 ]] || die 'Expected Ubuntu 24.04 x86_64.'
[[ $EUID != 0 ]] || die 'Run as the NUC login user, without sudo.'
[[ -f config.yaml ]] || die 'Copy config.example.yaml to config.yaml and fill it in first.'
if [[ $1 == --full || $1 == --rt ]]; then
    if [[ $1 == --rt && $(cat /sys/kernel/realtime 2>/dev/null || :) == 1 ]]; then
        echo 'RT kernel already active.'
        exit 0
    fi
    ./install.sh --internet
fi
if ! /usr/bin/python3 -c 'import yaml' 2>/dev/null; then
    [[ $1 == --full ]] || die "Install python3-yaml first."
    sudo apt-get update
    sudo apt-get install python3-yaml
fi
/usr/bin/python3 -B setup/configure.py --validate
login_user=$(/usr/bin/python3 -c 'import yaml; print(yaml.safe_load(open("config.yaml"))["nuc_user"])')
[[ $(id -un) == "$login_user" ]] || die 'Run on the NUC as the configured user.'
command -v ss >/dev/null || die "Install iproute2 first."
if ss -H -lnt | awk '{print $4}' | grep -E ':(4242|50051|50052|50151)$' >/dev/null; then
    die 'An existing controller or server port is in use.'
fi
exec 9>.local-install.lock
flock -n 9 || die 'Another installer is running.'
install_rt() {
    command -v pro >/dev/null || die 'Install ubuntu-advantage-tools and attach Ubuntu Pro first.'
    sudo pro enable realtime-kernel
    echo 'Review boot settings and reboot manually. Verify /sys/kernel/realtime afterwards.'
}
case "$1" in
    --rt)
        install_rt
        exit 0 ;;
    --network)
        shift
        exec /usr/bin/python3 -B setup/network.py lan "$@" ;;
    --full) ;;
    *) die 'Unknown mode.' ;;
esac

# Read paths without sourcing user-supplied YAML as shell code.
config_value() {
    /usr/bin/python3 -c 'import yaml,sys,os; print(os.path.expanduser(yaml.safe_load(open("config.yaml"))[sys.argv[1]]))' "$1"
}
DROID_ROOT=$(config_value droid_root)
CONDA_ROOT=$(config_value conda_root)
ENV_ROOT=$CONDA_ROOT/envs/polymetis-local
FAIRO=$DROID_ROOT/droid/fairo
POLY=$FAIRO/polymetis/polymetis
LIB=$POLY/src/clients/franka_panda_client/third_party/libfranka
state=$ROOT/.local/bootstrap
for path in "$DROID_ROOT" "$CONDA_ROOT"; do
    [[ $(realpath -m "$path") == "$HOME/"* && $(realpath -m "$path") == "$path" ]] || die "Use a dedicated directory under $HOME, without symlinks."
done
[[ "$CONDA_ROOT/" != "$DROID_ROOT/"* && "$DROID_ROOT/" != "$CONDA_ROOT/"* ]] || die 'Choose separate installation directories.'
signature=$(sha256sum config.yaml setup/versions.sh setup/conda-linux-64.lock setup/requirements.txt patches/fairo.patch | sha256sum)
if [[ -f $state/owner ]]; then
    [[ $(cat "$state/owner") == "$signature" ]] || die 'Installation inputs changed. Review the original installation first.'
else
    [[ ! -e "$DROID_ROOT" && ! -e "$ENV_ROOT" ]] || die 'Existing DROID or polymetis-local detected. No overwrite. Use ./install.sh --check.'
    [[ ! -e "$CONDA_ROOT" || -x "$CONDA_ROOT/bin/conda" ]] || die 'Unknown Conda directory.'
    echo 'Read patches/fairo.patch first. It changes robot limits, controller behavior and gripper handling.'
    echo 'This installation uses Miniconda and public Anaconda channels. Review the terms in docs/install.md.'
    read -r -p 'New NUC only. Type INSTALL after reviewing the patch and prerequisites: ' reply
    [[ $reply == INSTALL ]] || die 'Cancelled.'
    mkdir -p "$state"
    echo "$signature" > "$state/owner"
fi
./install.sh
source .local/settings.sh
if [[ ! -f $state/system ]]; then
    sudo apt-get update
    sudo apt-get install build-essential git curl ca-certificates pkg-config libssl-dev zlib1g-dev libfmt-dev libspdlog-dev libgl1 libglib2.0-0 libegl1 libglfw3 libusb-1.0-0-dev psmisc iproute2
    if ! id -nG "$NUC_USER" | tr ' ' '\n' | grep -qx dialout; then
        sudo usermod -aG dialout "$NUC_USER"
        echo 'Log out and back in to activate dialout membership.'
    fi
    touch "$state/system"
fi

if [[ ! -x $CONDA_ROOT/bin/conda ]]; then
    curl -fSL --retry 3 "https://repo.anaconda.com/miniconda/$MINICONDA" -o "$state/$MINICONDA"
    echo "$MINICONDA_SHA  $state/$MINICONDA" | sha256sum -c -
    bash "$state/$MINICONDA" -b -p "$CONDA_ROOT"
fi
if [[ ! -f $state/conda ]]; then
    [[ ! -e $ENV_ROOT ]] || die 'Incomplete or foreign Conda prefix. Inspect before resuming.'
    "$CONDA_ROOT/bin/conda" create --no-default-packages -y -p "$ENV_ROOT" --file setup/conda-linux-64.lock
    touch "$state/conda"
fi
source "$CONDA_ROOT/etc/profile.d/conda.sh"
conda activate "$ENV_ROOT"
[[ "$CONDA_PREFIX" == "$ENV_ROOT" ]] || die 'Incorrect environment.'
export PYTHONNOUSERSITE=1
export PIP_DISABLE_PIP_VERSION_CHECK=1
unset PYTHONPATH PREFIX
if [[ ! -f $state/pip ]]; then
    python -m pip install --no-deps -r setup/requirements.txt
    touch "$state/pip"
fi

checkout() {
    local repo=$1 rev=$2 dest=$3
    if [[ ! -e $dest/.git ]]; then
        git clone --no-checkout "https://github.com/$repo.git" "$dest"
        git -C "$dest" checkout --detach "$rev"
    fi
    [[ $(git -C "$dest" rev-parse HEAD) == "$rev" ]] || die "Unexpected revision in $dest"
}
checkout droid-dataset/droid "$DROID_REV" "$DROID_ROOT"
checkout facebookresearch/fairo "$FAIRO_REV" "$FAIRO"
checkout frankaemika/libfranka "$FRANKA_REV" "$LIB"
if [[ ! -e "$LIB/common/.git" ]]; then
    git -C "$LIB" submodule update --init -- common
fi
[[ $(git -C "$LIB/common" rev-parse HEAD) == "$COMMON_REV" ]] || die 'Unexpected common revision.'
git -C "$FAIRO" describe --tags >/dev/null
/usr/bin/python3 -B setup/apply_lab.py
bash setup/build.sh
echo 'Software built. Keep internet connected through kernel installation.'
if [[ $(cat /sys/kernel/realtime 2>/dev/null || :) != 1 ]]; then
    echo 'No active RT kernel. Ubuntu Pro must already be attached for this option.'
    if read -r -p 'Install Ubuntu Pro RT kernel now? [y/N] ' answer && [[ $answer =~ ^[Yy]$ ]]; then
        install_rt
    else
        echo 'RT pending. Complete the RT setup before using the robot.'
    fi
fi
if read -r -p 'Prepare an inactive robot Ethernet profile now? [y/N] ' answer && [[ $answer =~ ^[Yy]$ ]]; then
    /usr/bin/python3 -B setup/network.py lan || echo 'LAN setup incomplete. Retry ./install.sh --network.'
fi
echo 'Finish local LAN setup and any required reboot, then run ./check_setup.sh. No robot service started.'
