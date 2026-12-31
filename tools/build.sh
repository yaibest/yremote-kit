#!/bin/bash
# The engine and the examples, compiled: tools/build.sh [ios] [android]   (none named: both, at the same time)
# libyremote and its libraries: beside yremote-kit, else what tools/fetch-deps.sh fetched.
set -eu
K=$(cd "$(dirname "$0")/.." && pwd)
WANT=${*:-ios android}
O=() G=()
if [ -d "$K/build-deps/libyremote" ] && [ ! -d "$K/../libyremote" ]; then
    L=$K/build-deps/libyremote D=$K/build-deps/libyremote/build/deps/third_party
    O=(--lib "$L" --deps "$D") G=("-Pyremote.lib=$L" "-Pyremote.deps=$D")
fi
ios() {
    "$K/tools/build-engine.sh" --ident "$K/examples/ident.c" --out "$K/build-engine" ${O[@]+"${O[@]}"} ios
    (cd "$K/examples/ios" && xcodegen generate -q && xcodebuild build-for-testing -quiet -project Viewer.xcodeproj -scheme Viewer \
        -destination "generic/platform=iOS Simulator" ARCHS=arm64 -derivedDataPath "$K/build-engine/dd")
    echo "build: the iOS example ok"
}
android() {
    "$K/tools/build-engine.sh" --ident "$K/examples/ident.c" --out "$K/build-engine" ${O[@]+"${O[@]}"} android
    (cd "$K/examples/android" && ./gradlew -q :app:assembleDebug :uitest:assembleDebug ${G[@]+"${G[@]}"})
    echo "build: the Android example ok"
}
pids=()
for w in $WANT; do case $w in ios|android) (set -e; $w) & pids+=($!) ;; *) sed -n '2,3p' "$0" >&2; exit 2 ;; esac; done
rc=0
for p in "${pids[@]}"; do wait "$p" || rc=1; done
exit $rc
