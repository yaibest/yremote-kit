#!/bin/bash
# Nothing twice in a static library: a symbol two of its objects define is a library that is in it twice (the linker would
# take one of them, or stop).     tools/one-copy.sh <library.a>...        NM: another nm (the NDK's for Android's)
# Weak ones (the compiler's own helpers) may be in more than one object.
set -u
rc=0
for a in "$@"; do
    twice=$("${NM:-nm}" -g "$a" 2>/dev/null | awk 'NF == 3 && $2 ~ /^[TDBSRC]$/ { print $3 }' | sort | uniq -d)
    n=$("${NM:-nm}" -g "$a" 2>/dev/null | awk 'NF == 3 && $2 ~ /^[TDBSRC]$/' | wc -l | tr -d ' ')
    [ "$n" -gt 0 ] || { echo "one-copy: no symbols in $a" >&2; rc=1; continue; }
    if [ -n "$twice" ]; then echo "one-copy: twice in $a:" >&2; head -20 <<< "$twice" >&2; rc=1; fi
done
exit $rc
