# Sourced by both launchers. systemd runs them with a different HOME.
control_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$control_dir/../.local/settings.sh"
source "$CONDA_ROOT/etc/profile.d/conda.sh"
conda activate "$CONDA_ROOT/envs/polymetis-local"

# Polymetis reads its version via git describe. Limit trust to this checkout
# and this launcher's children. Do not modify root's global Git configuration.
repo="$DROID_ROOT/droid/fairo"
if [[ "$(realpath -e "$repo")" != "$repo" || "$(stat -c %U "$repo")" != "$NUC_USER" || "$(stat -c %U "$repo/.git")" != "$NUC_USER" ]]; then
    echo "Unexpected Polymetis repository path or owner" >&2
    exit 1
fi
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0=safe.directory
export GIT_CONFIG_VALUE_0="$repo"
git -C "$repo" describe --tags >/dev/null
