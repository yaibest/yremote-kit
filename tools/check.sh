#!/bin/bash
# What can be seen without building: the version is the CHANGELOG's newest; the two systems have the same reasons for a no,
# the same states and the same words; and nothing of anyone's in a public repository.
cd "$(dirname "$0")/.."
rc=0
no() { echo "check: $*"; rc=1; }

v=$(sed -nE 's/^#define YREMOTE_KIT_VERSION_(MAJOR|MINOR|PATCH) +//p' engine/kit.h | paste -sd. -)
c=$(sed -n 's/^## \([0-9][0-9.]*\) .*/\1/p' CHANGELOG.md | head -1)
[ -n "$v" ] && [ "$v" = "$c" ] || no "engine/kit.h says $v, CHANGELOG.md's newest is $c"

python3 - <<'P' || rc=1
import re, sys
def read(p): return open(p, encoding="utf-8").read()
def body(s, head):
    i = s.index(head); i = s.index("{", i); n = 0
    for j in range(i, len(s)):
        n += {"{": 1, "}": -1}.get(s[j], 0)
        if n == 0: return s[i + 1:j]
def bare(s): return re.sub(r"//[^\n]*", "", s)
def swift(s): return [w for l in re.findall(r"\bcase ([^\n]*)", bare(s)) for w in re.findall(r"(\w+)(?:\([^)]*\))?(?: = \d+)?(?:,|\s*$)", l.strip())]
def kotlin(s): return re.findall(r"\b([A-Z][A-Z0-9_]*)\b", bare(s).split(";")[0])
def snake(w): return re.sub(r"(?<!^)([A-Z])", r"_\1", w).upper()
F, S = "android/files/src/main/kotlin/best/yai/yremote/files/", "android/screen/src/main/kotlin/best/yai/yremote/screen/"
bad = 0
for what, a, ah, b, bh, only in (
    ("FilesWord", "ios/RemoteFiles/FilesWord.swift", "enum FilesWord", F + "FilesWord.kt", "enum class FilesWord", {"BACK", "MENU", "SHARE"}),   # (Android has a word for these where iOS has the system's own)
    ("RemoteRefusal", "ios/RemoteScreen/RemoteGrant.swift", "enum RemoteRefusal", S + "RemoteGrant.kt", "enum class RemoteRefusal", set()),
    ("RemoteState", "ios/RemoteScreen/RemoteSession.swift", "enum RemoteState", S + "RemoteSession.kt", "enum class RemoteState", set()),
):
    x = body(read(a), ah)
    if what == "RemoteRefusal": x = x.split("public var")[0]
    x, y = {snake(w) for w in swift(x)}, set(kotlin(body(read(b), bh)))
    if len(x) < 5 or x != y - only:
        print(f"check: {what}: iOS alone {sorted(x - y)}, Android alone {sorted(y - only - x)}"); bad = 1
sys.exit(bad)
P

if git rev-parse --show-toplevel > /dev/null 2>&1; then
    files() { git ls-files -co --exclude-standard | grep -vE '\.jar$|^gradlew|/gradlew'; }
    hit=$(files | tr '\n' '\0' | xargs -0 grep -nE '/(Users|home)/[a-z]|DEVELOPMENT_TEAM|BEGIN [A-Z ]*PRIVATE KEY|(^|[^0-9.])(192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.[0-9]|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.(com|me|cn|org|net)' /dev/null | grep -v '^tools/check\.sh:')
    [ -z "$hit" ] || no "not for a public repository:
$hit"
fi
[ $rc = 0 ] && echo "check ok"
exit $rc
