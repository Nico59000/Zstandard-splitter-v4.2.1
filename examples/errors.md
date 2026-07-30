# Error event examples

## JSON error stream

```sh
zstd-splitter -v -i -a json -b 4 archive.tar.zst.part.aaaaaa \
  4>errors.jsonl
```

## Human diagnostics disabled

```sh
zstd-splitter -x -i -a line -b 4 -n archive.tar.zst.part.aaaaaa \
  4>errors.events
```

## Progress and errors on independent descriptors

```sh
zstd-splitter -P -i -p json -u 3 -a json -b 4 \
  -R backup:/srv/archive archive.tar.zst.part.aaaaaa \
  3>progress.jsonl 4>errors.jsonl
```

## FIFO consumer

```sh
mkfifo /run/zss-errors
error-consumer </run/zss-errors &
zstd-splitter -P -i -a line -b 4 \
  -R backup:/srv/archive archive.tar.zst.part.aaaaaa \
  4>/run/zss-errors
```

The transfer continues if `error-consumer` closes early. With `-n`, the utility
restores human stderr diagnostics instead of becoming silent.
