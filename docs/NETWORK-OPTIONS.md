# Network options — zstd-splitter 4.2.1

This document is the source of truth for `-O NAME=VALUE` and `-F FILE`.

## Transaction invariant

Remote output moves from private staging to the final bundle only after the
requested size, SHA-256, codec, and optional content checks succeed.

## Baseline 4.0 settings

- transport: `transport`, `resume`, `bandwidth`
- publication: `atomic`, `lock`, `retain`, `cleanup`
- verification: `remote-verify`, `remote-extract`, `remote-fsync`, `allow-unverified`
- SSH: `identity`, `port`, `jump`, `known-hosts`, `host-key-policy`
- routing: `address-family`, `bind-interface`, `bind-address`
- liveness: `connect-timeout`, `server-alive-interval`, `server-alive-count`
- retry: `retry`, `retry-delay`, `retry-backoff`
- diagnostics: `dry-run`

## 4.1 optimization settings

- `profile=safe|lan|jumbo-lan|wan|high-latency|metered|unstable|archive`
- `jobs`, `sftp-buffer`, `sftp-requests`, `stream-block`
- `control-master`, `control-persist`
- `mtu-check`, `mtu-required`, `tune`

MTU support is diagnostic. It never changes interface or kernel settings.

## 4.2 administration settings

- repeated `-R` destinations and `quorum`
- `audit-log` and `gc-days`
- queries `health`, `inventory`, and `gc`
- relay action `-Y`

## Portability query

`-Q portability` reports remote SHA-256, stat, tar, find, sed, and ping
capabilities used by the maintenance layer.

## Safety limits

- remote paths are absolute and validated;
- host-key checking cannot be disabled;
- `remote-verify=none` requires `allow-unverified=yes`;
- newlines in network file names are refused;
- arbitrary autonomous multi-hop routing is not implemented.
