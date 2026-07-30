#!/bin/sh
set -eu
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
SCRIPT=$ROOT/src/zstd-splitter.sh
help=$($SCRIPT -h)

printf '%s\n' "$help" | grep -q 'portability' || { echo 'portability query missing' >&2; exit 1; }
"$SCRIPT" -Q config -O profile=lan -O jobs=2 -O dry-run=yes >/dev/null
"$SCRIPT" -Q config -O quorum=1 -O gc-days=7 -O dry-run=yes >/dev/null
printf 'feature matrix test passed for 4.2.1\n'
