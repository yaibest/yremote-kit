#!/bin/bash
# Builds the engine for phones, each system's whole build merged into one static library: every library once, whoever in the
# app uses it (docs/building.md).
#   tools/build-engine.sh --ident <file.c> --out <dir> [ios] [android] [options]        (no system named: both)
#     <dir>/out/YRemoteEngine.xcframework               iOS 17+: the device and the simulator, arm64 (Swift: import YRemoteEngine)
#     <dir>/out/android/<abi>/libyremote_engine.a       arm64-v8a, x86_64, API 26
#   --ident <file.c>      the program's identity (engine/kit.cmake)
#   --source <dir>        a CMake project of the program's own that calls yremote_kit(), instead of engine/
#   --target <name>       what is built of it (yremote_kit); more than one: --target again
#   --name <name>         the xcframework's (YRemoteEngine; the Swift module of the engine is YRemoteEngine whatever this is)
#   --module <Name=header.h>   one more Swift module in it, for a header of the program's own library; again for more
#   --lib <dir>           libyremote, when it is not beside yremote-kit; --deps <dir>: the libraries it needs
#   --debug
# The NDK: $ANDROID_NDK_HOME, else the newest under $ANDROID_HOME/ndk, Homebrew's android-commandlinetools or ~/Library/Android/sdk.
set -eu
KIT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$KIT/engine B= IDENT= LIB= DEPS= NAME=YRemoteEngine TYPE=Release WANT= TARGETS=() MODULES=()
usage() { sed -n '2,17p' "$0" >&2; exit 2; }
full() { echo "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; }
while [ $# -gt 0 ]; do
    case $1 in
    ios|android) WANT="$WANT $1" ;;
    --debug) TYPE=Debug ;;
    --ident|--out|--source|--target|--name|--module|--lib|--deps)
        [ $# -gt 1 ] || usage
        case $1 in
        --ident) IDENT=$(full "$2") ;;
        --out) mkdir -p "$2"; B=$(full "$2") ;;
        --source) SRC=$(full "$2") ;;
        --target) TARGETS+=("$2") ;;
        --name) NAME=$2 ;;
        --module) MODULES+=("$2") ;;
        --lib) LIB=$(full "$2") ;;
        --deps) DEPS=$(full "$2") ;;
        esac
        shift ;;
    *) usage ;;
    esac
    shift
done
[ -n "$B" ] || usage
[ -n "$IDENT" ] || [ "$SRC" != "$KIT/engine" ] || usage
WANT=${WANT:- ios android}
[ ${#TARGETS[@]} -gt 0 ] || TARGETS=(yremote_kit)
OUT=$B/out
mkdir -p "$OUT"
J=$(( $(sysctl -n hw.ncpu 2>/dev/null || nproc) / 2 ))   # (two of them at once)
ARGS=(-DCMAKE_BUILD_TYPE=$TYPE)
[ -z "$IDENT" ] || ARGS+=("-DYREMOTE_KIT_IDENT=$IDENT")
[ -z "$LIB" ] || ARGS+=("-DYREMOTE_KIT_LIB=$LIB")
[ -z "$DEPS" ] || ARGS+=("-DYREMOTE_KIT_DEPS=$DEPS")

build_one() {   # <dir> <libtool, or an llvm-ar's path> <cmake args...>
    local dir=$1 merge=$2; shift 2
    cmake -S "$SRC" -B "$dir" "${ARGS[@]}" "$@" > "$dir.log" 2>&1 && cmake --build "$dir" -j"$J" --target "${TARGETS[@]}" >> "$dir.log" 2>&1 \
        || { echo "build-engine: failed ($dir.log)" >&2; grep -E "error|Error" "$dir.log" | head -20 >&2; return 1; }
    local all="$dir/all.a"
    rm -f "$all"
    if [ "$merge" = libtool ]; then
        find "$dir" -name '*.a' -print0 | xargs -0 xcrun libtool -static -no_warning_for_no_symbols -o "$all"
        "$KIT/tools/one-copy.sh" "$all"
    else   # (addlib keeps objects of one name from two folders apart)
        { echo "create $all"; find "$dir" -name '*.a' | sed 's/^/addlib /'; echo save; echo end; } | "$merge" -M
        NM="$(dirname "$merge")/llvm-nm" "$KIT/tools/one-copy.sh" "$all"
    fi
    echo "   $(basename "$dir"): $(( $(wc -c < "$all") / 1024 )) KB"
}
all_of() { local p rc=0; for p in "$@"; do wait "$p" || rc=1; done; return $rc; }

if [[ " $WANT " == *" ios "* ]]; then
    pids=()
    for sdk in iphoneos iphonesimulator; do
        build_one "$B/ios-$sdk" libtool -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_SYSROOT=$sdk &
        pids+=($!)
    done
    all_of "${pids[@]}"
    # the headers: libyremote's from where this build took it, ybase's that they include
    cache() { sed -n "s/^$1:[A-Z]*=//p" "$B/ios-iphoneos/CMakeCache.txt" | head -1; }
    L=$(cache yremote_lib_SOURCE_DIR); [ -n "$L" ] || L=$(cache libyremote_SOURCE_DIR); [ -n "$L" ] || L=${LIB:-$KIT/../libyremote}
    Y=$(cache ybase_SOURCE_DIR); [ -n "$Y" ] || Y=${DEPS:-$KIT/..}/ybase
    H=$B/ios-headers
    rm -rf "$H" "$OUT/$NAME.xcframework"
    mkdir -p "$H/base"
    for l in base proto os session viewer; do mkdir -p "$H/yremote/$l"; cp "$L/src/yremote/$l"/*.h "$H/yremote/$l/"; done
    cp "$Y/src/base"/*.h "$H/base/"
    cp "$KIT/engine/kit.h" "$H/yremote_kit.h"
    { echo 'module YRemoteEngine {'
      for h in yremote_kit.h yremote/viewer/phone.h yremote/viewer/book.h yremote/viewer/termkeys.h yremote/proto/invite.h yremote/os/tree.h; do echo "    header \"$h\""; done
      echo '    export *'; echo '}'
      for m in ${MODULES[@]+"${MODULES[@]}"}; do
          cp "${m#*=}" "$H/"
          printf 'module %s {\n    header "%s"\n    export *\n}\n' "${m%%=*}" "$(basename "${m#*=}")"
      done; } > "$H/module.modulemap"
    xcodebuild -create-xcframework -library "$B/ios-iphoneos/all.a" -headers "$H" \
        -library "$B/ios-iphonesimulator/all.a" -headers "$H" -output "$OUT/$NAME.xcframework" > /dev/null
fi

if [[ " $WANT " == *" android "* ]]; then
    NDK=${ANDROID_NDK_HOME:-}
    for d in "${ANDROID_HOME:-/nonexistent}/ndk" /opt/homebrew/share/android-commandlinetools/ndk "$HOME/Library/Android/sdk/ndk"; do
        [ -n "$NDK" ] || { [ -d "$d" ] && NDK=$(find "$d" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1); } || true
    done
    [ -f "$NDK/build/cmake/android.toolchain.cmake" ] || { echo "build-engine: no Android NDK (ANDROID_NDK_HOME)" >&2; exit 1; }
    AR=$(ls "$NDK"/toolchains/llvm/prebuilt/*/bin/llvm-ar | head -1)
    pids=()
    for abi in arm64-v8a x86_64; do
        (build_one "$B/android-$abi" "$AR" -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI=$abi -DANDROID_PLATFORM=android-26
         mkdir -p "$OUT/android/$abi" && cp "$B/android-$abi/all.a" "$OUT/android/$abi/libyremote_engine.a") &
        pids+=($!)
    done
    all_of "${pids[@]}"
fi
echo "build-engine: done ($OUT)"
