# Structured error and retry event protocol

Version 4.2.1 provides an opt-in, newline-delimited error event channel for file
operations, integrity failures, compression/extraction failures, SSH/SFTP
transfers, and retry lifecycle events. It is separate from normal stdout and
from the progress channel.

## Command-line options

```text
-a MODE       off, line, or json; default: off
-b FD         output descriptor from 1 to 9; default: 2 (stderr)
-n            suppress human error text; requires -a line or -a json
```

Environment defaults:

```text
ZSTD_SPLITTER_ERROR_MODE
ZSTD_SPLITTER_ERROR_FD
ZSTD_SPLITTER_ERROR_HUMAN   # 1 or 0
```

Command-line options override the environment. Human diagnostics remain enabled
by default for backward compatibility.

## Pipeline safety

Structured errors never use stdout unless descriptor 1 is explicitly selected.
A dedicated descriptor is recommended:

```sh
zstd-splitter -x -i -a json -b 4 archive.tar.zst.part.aaaaaa \
  4>errors.jsonl
```

Progress and errors can be captured independently:

```sh
zstd-splitter -P -i -p json -u 3 -a json -b 4 \
  -R backup:/srv/archive archive.tar.zst.part.aaaaaa \
  3>progress.jsonl 4>errors.jsonl
```

If a FIFO, pipe, or consumer closes the error descriptor, the utility ignores
SIGPIPE for that write, disables structured error output, and continues the
underlying operation. If `-n` suppressed human diagnostics, stderr diagnostics
are restored and a single fallback notice is emitted. Closure of the observer
channel never changes the archive or transfer result.

A terminal progress bar and structured errors may not share one descriptor.
Line/JSON progress and error records may share a descriptor because each event
is a complete newline-delimited record with a distinct prefix or JSON `type`.

## Line protocol

Each record contains fourteen tab-separated fields:

```text
ZSS_ERROR  1  SEVERITY  CODE  STAGE  OPERATION  STATE  EXIT_STATUS
           RETRYABLE  ATTEMPT  MAX_ATTEMPTS  TIMESTAMP  TARGET  MESSAGE
```

Example:

```text
ZSS_ERROR	1	warning	ZSS-R-RETRY-SCHEDULED	network	network_put_one	retry-scheduled	7	yes	1	4	1785175344	backup:/srv/archive	retry scheduled in 3s
```

## JSON Lines protocol

```json
{"type":"zstd-splitter-error","protocol":1,"severity":"error","code":"ZSS-E-RETRY-EXHAUSTED","stage":"network","operation":"network_put_one","state":"retry-exhausted","exit_status":7,"retryable":"yes","attempt":4,"max_attempts":4,"timestamp":1785175344,"target":"backup:/srv/archive","message":"network operation failed after 4 attempts"}
```

Every physical line is a complete JSON object.

## Stable code families

```text
ZSS-E-USAGE             invalid options or operands
ZSS-E-DEPENDENCY        required command or backend unavailable
ZSS-E-COMPRESS          source, tar, compression, or split failure
ZSS-E-JOIN              split-part reconstruction failure
ZSS-E-EXTRACT           decompression or extraction failure
ZSS-E-INTEGRITY         manifest, checksum, or restored-content failure
ZSS-E-TRANSFER          push, pull, or relay failure
ZSS-E-NETWORK           network setup or query failure
ZSS-E-QUORUM            fan-out or relay quorum not reached
ZSS-E-RETRY-EXHAUSTED   retry budget exhausted
ZSS-E-INTERRUPTED       HUP, INT, QUIT, or TERM interruption
ZSS-E-UNHANDLED         non-zero exit not already reported
ZSS-R-RETRY-SCHEDULED   a retry has been scheduled
ZSS-R-RETRY-RECOVERED   a later attempt succeeded
```

Consumers should primarily branch on `CODE` and `STATE`, and tolerate unknown
future codes.

## Retry semantics

The network option `retry=N` means N retries after the initial attempt. Events
therefore report `max_attempts=N+1`. A transient failure emits
`retry-scheduled`; a later success emits `retry-recovered`; final exhaustion
emits `retry-exhausted` and the command returns non-zero.

Local destructive operations are not automatically retried. This avoids
repeating partial filesystem mutations without an explicit transaction model.
They still emit structured terminal errors with the active stage and target.

## Fan-out and quorum

A failed destination can emit retry and transfer errors while the overall
command still succeeds because another destination satisfies the quorum. The
process exit status remains the authoritative aggregate result. If the quorum
itself is not reached, a final `ZSS-E-QUORUM` event is emitted.

## Exit status

```text
0       aggregate operation succeeded
1       runtime, integrity, filesystem, compression, extraction, or network failure
2       command-line or configuration error
129+    interruption by a caught signal
```

Raw stderr produced by external compressors, SSH, or SFTP is not rewritten.
Use a dedicated structured descriptor when a supervisor needs deterministic
machine-readable events.
