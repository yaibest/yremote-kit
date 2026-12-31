#!/bin/bash
# libyremote at the commit of deps.lock, and through its own deps.lock the libraries it needs, into build-deps/, for a
# checkout of this repository alone. In a program's third_party/ the ones beside yremote-kit are used and this is not needed.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
read -r url rev <<<"$(awk '$1 == "libyremote" { print $2, $3 }' "$ROOT/deps.lock")"
D=$ROOT/build-deps/libyremote
if [ ! -f "$D/.git/fetched" ] || [ "$(git -C "$D" rev-parse HEAD)" != "$rev" ]; then
    rm -rf "$D"
    mkdir -p "$ROOT/build-deps"
    git clone -q --filter=blob:none --no-checkout "$url" "$D"
    git -C "$D" checkout -q "$rev"
    touch "$D/.git/fetched"
    echo "deps: libyremote $rev"
fi
"$D/tools/fetch-deps.sh"
