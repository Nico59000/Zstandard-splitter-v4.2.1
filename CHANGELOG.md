# Changelog


## Runtime security audit revision — 2026-07-28

- Correct POSIX remote-shell quoting and add command-injection regression tests.
- Add private extraction and pull staging with transactional publication and rollback.
- Register cleanup traps across every branch, including 4.0/4.0.1.
- Abort active remote staging and close persistent SSH control masters on exit.
- Ignore ambient `TMPDIR`; add trusted `ZSTD_SPLITTER_TMPDIR` and private control state.
- Reject special source objects, control-character paths, ambiguous manifests, and unsafe jump targets.
- Escape terminal and JSON control bytes; protect inventory and garbage-collection output.
- Add static and adversarial runtime-security test suites and a full security report.
- Harden privileged install/uninstall helpers and test symlink-safe removal.

## Error event channel extension

- Added opt-in `line` and JSON Lines error events through `-a MODE` and `-b FD`.
- Added stable error codes and file/integrity/transfer operation context.
- Added catchable retry lifecycle events and aggregate quorum failure reporting.
- Added safe broken-pipe fallback and optional `-n` human-diagnostic suppression.
- Added `docs/ERRORS.md`, examples, and automated error-channel tests.


## Documentation and feature-matrix audit — 2026-07-27

- Document the internal `.sh` architecture and security-sensitive function contracts.
- Make built-in help and manpage expose only capabilities available in this release.
- Add executable documentation and feature-matrix regression tests.
- Pin the six-release capability matrix, including the absence of distributed
  multi-hop vector routing.

## 4.2.1 — 2026-07-26

- Retains all 4.2 capabilities and manifest compatibility.
- Selects `sha256sum`, `shasum -a 256`, `sha256 -q`, or `openssl dgst -sha256` locally and remotely.
- Detects GNU `stat -c %s`, BSD/macOS `stat -f %z`, or falls back to `wc -c`.
- Replaces `tar -C` with portable subshell `cd` invocation.
- Removes GNU-only depth options from remote inventory and garbage collection.
- Adds Linux and BSD/macOS route and path-MTU diagnostic variants.
- Replaces non-portable JSON `sed` escapes with an `awk` character encoder.
- Adds `-Q portability`, portable package verification, and compatibility tests.

## 4.2 — 2026-07-26

- Added multi-destination fan-out, quorum, relay, remote inventory, health, garbage collection, and JSON Lines audit logging.
- Corrected recursive strict-inventory path isolation for sibling filesystem objects.

## 4.1 — 2026-07-26

- Added network profiles, SFTP tuning, parallel part transfers, connection multiplexing, MTU diagnostics, and adaptive recommendations.

## 4.0 — 2026-07-26

- Added transactional SSH/SFTP push and pull, strict remote verification, staging, locking, remote extraction, and atomic publication.

## 3.0 — 2026-07-26

- Added strict SHA-256 manifests for source inventories, compressed archives, split parts, reconstruction, extraction, and restored-content validation.

## EIGIIB documentation and architecture review — 2026-07-28

- aligned code comments, help, README, man page, examples, configuration, and feature gates;
- added a layered documentation index and executable EIGIIB review;
- no archive format or runtime feature level changed.
