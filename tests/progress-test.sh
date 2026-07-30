#!/bin/sh
set -eu
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
SCRIPT=$ROOT/src/zstd-splitter.sh
TMP=${TMPDIR:-/tmp}/zstd-splitter-progress.$$
trap 'rm -rf "$TMP"' 0 1 2 3 15
mkdir -p "$TMP/source/sub"

# Incompressible input makes split and reconstruction progress observable.
dd if=/dev/urandom of="$TMP/source/sub/payload.bin" bs=1024 count=192 2>/dev/null
printf 'progress protocol test\n' >"$TMP/source/readme.txt"

"$SCRIPT" -c -i -p line -u 3 -w 1 -s 32K "$TMP/source" \
    3>"$TMP/compress.events" >"$TMP/compress.stdout"

grep -q '^ZSS_PROGRESS[[:space:]]' "$TMP/compress.events"
grep -q '[[:space:]]compress-split[[:space:]]' "$TMP/compress.events"
grep -q '[[:space:]]assemble[[:space:]]' "$TMP/compress.events"
grep -q '[[:space:]]publish-local[[:space:]]' "$TMP/compress.events"
if grep -q ZSS_PROGRESS "$TMP/compress.stdout"; then
    printf 'progress contaminated stdout\n' >&2
    exit 1
fi

"$SCRIPT" -x -i -f -p json -u 3 -d "$TMP/restored" \
    "$TMP/source.tar.zst.part.aaaaaa" \
    3>"$TMP/extract.jsonl" >"$TMP/extract.stdout"

grep -q '"type":"zstd-splitter-progress"' "$TMP/extract.jsonl"
grep -q '"stage":"join"' "$TMP/extract.jsonl"
grep -q '"stage":"decompress-extract"' "$TMP/extract.jsonl"
grep -q '"stage":"verify-content"' "$TMP/extract.jsonl"
cmp "$TMP/source/sub/payload.bin" "$TMP/restored/source/sub/payload.bin"

# A supervisor may close the progress pipe early. This must disable progress,
# not abort the archive operation or emit a noisy broken-pipe diagnostic.
rm -f "$TMP/source.tar.zst" "$TMP/source.tar.zst.manifest.sha256" "$TMP/source.tar.zst.part."??????
mkfifo "$TMP/progress.fifo"
(
    IFS= read -r first_event <"$TMP/progress.fifo"
    printf '%s\n' "$first_event" >"$TMP/first-event"
) &
reader_pid=$!
"$SCRIPT" -c -i -p line -u 3 -s 32K "$TMP/source" \
    3>"$TMP/progress.fifo" >"$TMP/epipe.stdout" 2>"$TMP/epipe.stderr"
wait "$reader_pid"
test -f "$TMP/source.tar.zst.part.aaaaaa"
test ! -s "$TMP/epipe.stderr"
grep -q '^ZSS_PROGRESS' "$TMP/first-event"

printf 'progress protocol and closed-consumer test passed\n'
