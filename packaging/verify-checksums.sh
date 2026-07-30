#!/bin/sh
set -eu
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
MANIFEST=$ROOT/checksums/SHA256SUMS

sha_file()
{
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum <"$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 <"$1" | awk '{print $1}'
    elif command -v sha256 >/dev/null 2>&1; then
        sha256 -q <"$1" | awk 'NR == 1 {print $1}'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 <"$1" | awk 'NR == 1 {print $NF}'
    else
        printf '%s\n' 'No supported SHA-256 command found.' >&2
        return 127
    fi
}

status=0
while IFS='  ' read -r expected relative; do
    [ -n "$expected" ] || continue
    case $expected in \#*) continue ;; esac
    file=$ROOT/$relative
    if [ ! -f "$file" ]; then
        printf '%s: MISSING\n' "$relative"
        status=1
        continue
    fi
    actual=$(sha_file "$file") || exit 1
    if [ "$actual" = "$expected" ]; then
        printf '%s: OK\n' "$relative"
    else
        printf '%s: FAILED\n' "$relative"
        status=1
    fi
done <"$MANIFEST"
exit "$status"
