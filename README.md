# zstd-splitter 4.2.1

`zstd-splitter` is a POSIX `/bin/sh` utility for tar-compatible compression,
splitting, strict integrity, reconstruction, extraction, and SSH/SFTP transfer.

## Quick start

```sh
zstd-splitter -c -i -s 1G /srv/data
zstd-splitter -v -i data.tar.zst.part.aaaaaa
zstd-splitter -x -i -d restored data.tar.zst.part.aaaaaa
zstd-splitter -P -i -R backup@nas:/srv/backups data.tar.zst.part.aaaaaa
```

Supported engines: `zstd`, `gzip`, `bzip2`, `xz`, `lzma`, `lzip`, `lzop`,
and `lz4`, when installed.

## Release scope

| Layer | This package |
|---|---|
| 3.0 integrity | source inventory, archive SHA-256, per-part SHA-256, restored-tree validation |
| 4.0 transport | SSH/SFTP staging, retry, verification, locking, atomic publication |
| 4.2.1 focus | multi-destination administration plus macOS/BSD utility abstraction |
| 4.1 optimization | profiles, parallel parts, SFTP windows, connection reuse, MTU diagnostics |
| 4.2 administration | fan-out, quorum, relay, health, inventory, garbage collection, JSONL audit |

Arbitrary autonomous multi-hop vector routing is not implemented in 4.x.

## Integrity and runtime model

- Strict mode (`-i`) validates source, archive, parts, and restored content.
- Local and remote publication use private staging and rollback.
- Host-key checking defaults to `strict`; forwarding is not enabled.
- SHA-256 proves integrity, not manifest origin. Protect or sign manifests.

Detailed contracts: `docs/INTEGRITY-MANIFEST.md`, `docs/RUNTIME-SECURITY.md`,
and `docs/SECURITY.md`.

## Network optimization

Profiles: `safe`, `lan`, `jumbo-lan`, `wan`, `high-latency`, `metered`,
`unstable`, and `archive`. Jumbo support is diagnostic; it never changes
MTU, TCP, firewall, or kernel settings.

```sh
zstd-splitter -P -i -R backup@nas:/srv/backups \
  -O profile=lan -O jobs=4 data.tar.zst.part.aaaaaa
```

## Administration

```sh
zstd-splitter -P -i -R host-a:/archive -R host-b:/archive \
  -O quorum=1 data.tar.zst.part.aaaaaa
zstd-splitter -Q inventory -R host-a:/archive
zstd-splitter -Y -i -R source:/archive/a.bundle/a.tar.zst.part.aaaaaa \
  -R mirror:/archive
```

## Progress and structured errors

Progress (`-p`) and error events (`-a`) are opt-in. Use dedicated file
descriptors to keep `stdout` pipeline-safe:

```sh
zstd-splitter -P -i -p json -u 3 -a json -b 4 \
  -R backup:/archive PART 3>progress.jsonl 4>errors.jsonl
```

A closed observer channel does not abort the archive operation. See
`docs/PROGRESS.md` and `docs/ERRORS.md`.

## macOS/BSD maintenance layer

SHA-256 backends are selected from `sha256sum`, `shasum -a 256`,
`sha256 -q`, and `openssl dgst -sha256`. File size and network diagnostics
also select GNU or BSD/macOS forms. See `docs/PORTABILITY.md`.

## Installation

```sh
sudo sh packaging/install.sh
man zstd-splitter
```

## Documentation and tests

`docs/INDEX.md` routes operators and maintainers to the single source of truth.
Code and documentation follow EIGIIB: **Explicit Is Good, Implicit Is Better;**
**too explicit is never good.** See `docs/EIGIIB.md`.

```sh
sh tests/eigiib-documentation-test.sh
sh tests/feature-matrix-test.sh
sh tests/smoke-test.sh
sh tests/network-dry-run.sh
sh tests/mock-network-test.sh
sh tests/progress-test.sh
sh tests/error-events-test.sh
sh tests/portability-test.sh
sh tests/runtime-static-audit.sh
sh tests/runtime-security-test.sh
```

Mocked SSH/SFTP tests validate deterministic transactions; they do not claim
coverage of every physical operating system or network.

## Tiers Security Survey 
A warning is thrown by sed command usage dependency about \n , that is probably not alarming , but to obtain that warning at a certain moment that can mean sed command try to elevate above the grants permitted by the designed posix env secure lock . If someone can check the sed source code to be certain there is no such illegimitate elevation , that can be useful for everyone ... By design Zstd-splitter does not permit such elevation , that can be the reason of the warning thrown or else it is a sed non-posix compliance bugg.

## comparison   
don't know if here we equal the Victorinox Swiss Champ XAVT but it is promising . 
