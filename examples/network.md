# Network examples — 4.2.1

```sh
# Transactional push
zstd-splitter -P -i -R backup@host:/srv/backups PART

# Verified pull
zstd-splitter -G -i \
  -R backup@host:/srv/backups/a.bundle/a.tar.zst.part.aaaaaa -d downloaded

# Profile and bounded parallelism
zstd-splitter -P -i -R backup@host:/srv/backups \
  -O profile=lan -O jobs=4 PART

# Non-destructive route/MTU diagnostics
zstd-splitter -Q network -R backup@host:/srv/backups \
  -O profile=jumbo-lan -O tune=adaptive

# Remote portability report
zstd-splitter -Q portability -R backup@host:/srv/backups

# Fan-out with quorum
zstd-splitter -P -i -R host-a:/archive -R host-b:/archive \
  -O quorum=1 PART

# Inventory and guarded garbage collection
zstd-splitter -Q inventory -R host-a:/archive
zstd-splitter -Q gc -f -R host-a:/archive -O gc-days=14

# Coordinator-mediated relay
zstd-splitter -Y -i -R source:/archive/a.bundle/a.tar.zst.part.aaaaaa \
  -R mirror:/archive
```
