#!/usr/bin/env sh
set -e
MIRROR=https://github.com/etcd-io/etcd/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT INT TERM

fail() {
    echo "dl-checksum.sh: $*" >&2
    exit 1
}

dl()
{
    local ver="$1"
    local lshasum="$2"
    local os="$3"
    local arch="$4"
    local archive_type="${5:-tar.gz}"
    local platform="${os}-${arch}"
    local file="etcd-${ver}-${platform}.${archive_type}"
    local url="$MIRROR/$ver/$file"
    local sum
    sum=$(awk -v f="$file" '$2 == f || $2 == "*" f { print $1 }' "$lshasum")
    if ! printf '%s\n' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        fail "no valid sha256 for $file in $MIRROR/$ver/SHA256SUMS (got '$sum')"
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver="$1"
    local rshasum="$MIRROR/$ver/SHA256SUMS"
    local lshasum="$DIR/etcd-${ver}-SHA256SUMS"

    curl -fsSL --proto '=https' --tlsv1.2 -o "$lshasum" "$rshasum" \
        || fail "unable to download $rshasum"

    printf "  # %s\n" "$rshasum"
    printf "  %s:\n" "$ver"
    dl "$ver" "$lshasum" darwin amd64 zip
    dl "$ver" "$lshasum" darwin arm64 zip
    dl "$ver" "$lshasum" linux amd64
    dl "$ver" "$lshasum" linux arm64
    dl "$ver" "$lshasum" linux ppc64le
    dl "$ver" "$lshasum" linux s390x
    dl "$ver" "$lshasum" windows amd64 zip
}

for v in "${@:-v3.7.4}"; do
    dl_ver "$v"
done
