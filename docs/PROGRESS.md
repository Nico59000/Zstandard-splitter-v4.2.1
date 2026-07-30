# Progress reporting protocol

Progress reporting is opt-in and is designed not to corrupt data streams or
normal command output. By default it is disabled. When enabled, it is written
to file descriptor 2 (`stderr`) unless another descriptor is selected.

## Command-line options

```text
-p MODE       off, auto, bar, line, or json
-u FD         output descriptor from 1 to 9; default 2
-w SECONDS    refresh interval for watched stages; default 1
```

Environment equivalents are also accepted:

```text
ZSTD_SPLITTER_PROGRESS
ZSTD_SPLITTER_PROGRESS_FD
ZSTD_SPLITTER_PROGRESS_INTERVAL
ZSTD_SPLITTER_PROGRESS_WIDTH
```

Command-line options override environment defaults.

## Renderers

- `off`: no progress output.
- `auto`: `bar` when the selected descriptor is a terminal, otherwise `line`.
- `bar`: carriage-return terminal display, with one final newline per stage.
- `line`: stable tab-separated, newline-delimited protocol.
- `json`: stable JSON Lines protocol, one object per event.

`stdout` is never used unless descriptor 1 is explicitly selected.

## Safe process integration

Capture JSON Lines independently from normal output:

```sh
zstd-splitter -c -i -p json -u 3 -s 1G /srv/data \
  3>progress.jsonl
```

Feed a supervisor through a FIFO:

```sh
mkfifo /run/zstd-splitter.progress
consumer </run/zstd-splitter.progress &
zstd-splitter -P -i -p line -u 3 \
  -R backup:/srv/archive archive.tar.zst.part.aaaaaa \
  3>/run/zstd-splitter.progress
```

If the progress consumer closes its descriptor early, progress is disabled and
the archive or network operation continues. A closed dedicated descriptor does
not turn a successful transfer into a failure.

## Line protocol

Each record has ten tab-separated fields:

```text
ZSS_PROGRESS  1  STAGE  STATE  CURRENT  TOTAL  PERCENT  UNIT  ELAPSED  MESSAGE
```

The first two fields identify protocol version 1. `STATE` is `start`, `running`,
`done`, or `failed`.

Example:

```text
ZSS_PROGRESS	1	upload	running	67108864	134217728	50	bytes	8	part.aaaaba
```

## JSON Lines protocol

```json
{"type":"zstd-splitter-progress","protocol":1,"stage":"upload","state":"running","current":67108864,"total":134217728,"percent":50,"unit":"bytes","elapsed_seconds":8,"message":"part.aaaaba"}
```

Every physical line is a complete JSON object.

## Determinate and indeterminate stages

A determinate event has `total > 0` and a percentage from 0 through 100.
An indeterminate event has `total = 0` and `percent = -1`.

Determinate stages include part verification, part concatenation, verification
archive assembly, local publication, aggregate upload/download, relay, and
remote bundle publication.

Compression and split are reported from the compressed bytes already emitted
into part files. Their final compressed size is unknown until the compressor
finishes, so the stage is intentionally indeterminate. Decompression and tar
extraction similarly report restored bytes without claiming a false total.

For parallel SFTP uploads, aggregate progress advances after each successfully
verified batch. It does not claim byte-level visibility inside an individual
SFTP process.

## Stage names

Common local stages:

```text
source-inventory
compress-split
assemble
verify-archive
integrity-finalize
publish-local
verify-parts
join
decompress-extract
verify-content
```

Network stages:

```text
upload
download-metadata
download
remote-verify
remote-publish
relay
```

Consumers should ignore unknown stage names so future releases can add stages
without breaking protocol compatibility.
