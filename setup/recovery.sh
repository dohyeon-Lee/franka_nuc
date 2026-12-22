# Only a private prefix created for this installation can be set aside.
# Atomic directory renames retain any interrupted files for inspection.
prepare_prefix() {
    local key=$1 dest=$2 marker="$state/$1.pending" stamp
    if [[ -L "$dest" ]]; then die "Refusing symlink $dest"; fi
    if [[ -e "$dest" ]]; then
        [[ -f "$marker" && $(cat "$marker") == "$dest" && -d "$dest" && -O "$dest" ]] ||
            die "Unmanaged installation left untouched at $dest"
        stamp=$(date +%s%N)
        echo "Incomplete installation detected at $dest."
        read -r -p 'Type RETRY to preserve this directory and install a fresh copy: ' answer
        [[ $answer == RETRY ]] || die 'Existing directory left untouched.'
        mv -T "$dest" "$dest.interrupted-$stamp"
        echo "Previous files preserved in $dest.interrupted-$stamp"
    fi
    printf '%s\n' "$dest" > "$marker"
}

checkout() {
    local repo=$1 rev=$2 dest=$3 tmp
    if [[ ! -e $dest/.git ]]; then
        if [[ -e $dest ]]; then
            [[ -d $dest && ! -L $dest && -z $(ls -A "$dest") ]] || die "Unexpected files in $dest"
        fi
        mkdir -p "$(dirname "$dest")"
        tmp=$(mktemp -d "$dest.partial.XXXXXXXX")
        git clone --no-checkout "https://github.com/$repo.git" "$tmp"
        git -C "$tmp" checkout --detach "$rev"
        mv -T "$tmp" "$dest"
    fi
    [[ $(git -C "$dest" rev-parse HEAD) == "$rev" ]] || die "Unexpected revision in $dest"
}
