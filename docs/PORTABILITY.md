# Portability layer — version 4.2.1

## Scope

Version 4.2.1 targets POSIX `/bin/sh` environments with particular attention to GNU/Linux, macOS, FreeBSD, OpenBSD, NetBSD, and systems using BusyBox or mixed userlands. It does not claim that every optional compressor or every OpenSSH feature exists on every platform.

## SHA-256 abstraction

The script probes, in order:

```text
sha256sum
shasum -a 256
sha256 -q
openssl dgst -sha256
```

Both local and remote checks read file bytes from standard input. Output parsers retain only the hexadecimal digest. A remote preflight succeeds when at least one backend is available.

## File sizes and stat

The local and remote size layers probe:

```text
stat -c %s FILE     # GNU
stat -f %z FILE     # BSD/macOS
wc -c < FILE        # fallback
```

The fallback is slower only for unusual filesystems or very large sparse files, but is widely portable.

## Tar invocation

The program does not require `tar -C`. It creates and extracts streams using:

```sh
( cd "$directory" && tar -cf "$fifo" "./$name" )
( cd "$destination" && tar -xf "$fifo" )
```

This form works with GNU tar and bsdtar and preserves the existing archive layout.

## Find usage

Remote inventory uses shell globbing for the root and one directory level below it. Garbage collection enumerates immediate staging children with shell globbing and then applies only POSIX find primaries:

```text
-prune
-mtime
-print
-exec ... \;
```

No `-maxdepth`, `-mindepth`, or `-exec ... +` is required.

## Ping and route diagnostics

Route display attempts:

```text
ip route get HOST
route -n get HOST
route get HOST
```

DF path-MTU probing is supported as follows:

```text
Linux:          ping -c 1 -W 2 -M do -s PAYLOAD HOST
Darwin/FreeBSD: ping -c 1 -D -s PAYLOAD HOST
```

Other ping variants are treated as unsupported for strict DF confirmation. The script reports that no MTU claim can be made rather than interpreting a generic ping as jumbo-frame proof.

## Sed and awk

Configuration filtering and shell/SFTP quoting use POSIX sed expressions. JSON escaping is implemented by an awk character loop so that tab, carriage return, newline, quote, and backslash handling does not depend on GNU sed escape syntax.

## OpenSSH variability

The network layer uses options supported by contemporary OpenSSH clients, including SFTP buffer/request tuning and optional ProxyJump. Older vendor clients may lack individual options. Use:

```sh
zstd-splitter -Q portability -R host:/absolute/path
```

and a dry run before production deployment.

## Tested in the build environment

The packaged tests validate:

- normal GNU/Linux execution;
- `shasum -a 256` with a BSD-style `stat -f %z` wrapper;
- `openssl dgst -sha256` with BSD-style stat;
- `sha256 -q` through a compatibility wrapper with BSD-style stat;
- a complete mocked SSH/SFTP publication and pull where the remote environment has `shasum` but no `sha256sum`.

No claim is made that the package was executed on physical macOS or BSD hosts in the generation environment.
