# Progress examples

Interactive terminal bar:

```sh
zstd-splitter -c -i -p auto -s 500M /srv/data
```

Machine-readable local extraction events:

```sh
zstd-splitter -x -i -p json -u 3 -d restored \
  archive.tar.zst.part.aaaaaa 3>extract-progress.jsonl
```

Machine-readable push events while preserving ordinary output:

```sh
zstd-splitter -P -i -p line -u 3 \
  -R backup@nas:/srv/archive \
  archive.tar.zst.part.aaaaaa \
  3>push-progress.events
```

Environment-driven systemd-style invocation:

```sh
ZSTD_SPLITTER_PROGRESS=json \
ZSTD_SPLITTER_PROGRESS_FD=3 \
zstd-splitter -G -i \
  -R backup:/srv/archive/data.bundle/data.tar.zst.part.aaaaaa \
  -d /srv/restore 3>/run/zstd-splitter/progress.jsonl
```
