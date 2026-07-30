#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
SCRIPT=$ROOT/src/zstd-splitter.sh
TMP=${TMPDIR:-/tmp}/zstd-splitter-errors.$$
MOCK=$TMP/bin
REMOTE=$TMP/remote
DATA=$TMP/data
trap 'rm -rf "$TMP"' 0 1 2 3 15
mkdir -p "$MOCK" "$REMOTE" "$DATA/source"

# Local filesystem failure: JSON is separate from stdout and human stderr.
set +e
"$SCRIPT" -c -s 1M -a json -b 3 /definitely/missing   3>"$TMP/local.jsonl" >"$TMP/local.out" 2>"$TMP/local.err"
status=$?
set -e
[ "$status" -ne 0 ]
test ! -s "$TMP/local.out"
grep -q '"type":"zstd-splitter-error"' "$TMP/local.jsonl"
grep -q '"code":"ZSS-E-COMPRESS"' "$TMP/local.jsonl"
grep -q 'source does not exist' "$TMP/local.err"

# Structured-only mode.
set +e
"$SCRIPT" -c -s 1M -a line -b 3 -n /definitely/missing   3>"$TMP/local.events" >"$TMP/silent.out" 2>"$TMP/silent.err"
status=$?
set -e
[ "$status" -ne 0 ]
test ! -s "$TMP/silent.err"
grep -q '^ZSS_ERROR' "$TMP/local.events"

# Closed FIFO consumer: operation still fails for its real reason, not SIGPIPE,
# and human stderr is restored because -n had suppressed it.
mkfifo "$TMP/closed.fifo"
( exec 7<"$TMP/closed.fifo"; : ) &
reader=$!
set +e
"$SCRIPT" -c -s 1M -a json -b 3 -n /definitely/missing   3>"$TMP/closed.fifo" >"$TMP/closed.out" 2>"$TMP/closed.err"
status=$?
set -e
wait "$reader" 2>/dev/null || :
[ "$status" -eq 1 ]
grep -q 'structured error channel closed; falling back to stderr' "$TMP/closed.err"

cat >"$MOCK/ssh" <<'PYSSH'
#!/usr/bin/env python3
import subprocess, sys
raise SystemExit(subprocess.call(['/bin/sh','-c',sys.argv[-1]], stdin=sys.stdin, stdout=sys.stdout, stderr=sys.stderr))
PYSSH
cat >"$MOCK/sftp" <<'PYSFTP'
#!/usr/bin/env python3
import os, shlex, shutil, sys
counter=os.environ.get('ZSS_TEST_COUNTER')
mode=os.environ.get('ZSS_TEST_FAIL_MODE','none')
n=0
if counter:
    try: n=int(open(counter).read().strip())
    except Exception: n=0
    n += 1
    open(counter,'w').write(str(n))
if mode == 'always' or (mode == 'once' and n == 1):
    print('simulated sftp failure', file=sys.stderr)
    raise SystemExit(7)
args=sys.argv[1:]; batch=None; i=0
while i < len(args):
    if args[i] == '-b': batch=args[i+1]; i += 2
    elif args[i] in ('-B','-R','-l','-P','-i','-J','-o'): i += 2
    else: i += 1
if not batch: raise SystemExit(2)
for raw in open(batch, encoding='utf-8'):
    p=shlex.split(raw.strip())
    if not p: continue
    j=1
    if j < len(p) and p[j] == '-a': j += 1
    src,dst=p[j],p[j+1]
    os.makedirs(os.path.dirname(dst) or '.', exist_ok=True)
    shutil.copyfile(src,dst)
PYSFTP
chmod +x "$MOCK/ssh" "$MOCK/sftp"
printf 'alpha
' >"$DATA/source/a.txt"
"$SCRIPT" -c -i -s 16K "$DATA/source" >/dev/null

# One transient failure followed by recovery.
: >"$TMP/count"
ZSS_TEST_COUNTER="$TMP/count" ZSS_TEST_FAIL_MODE=once PATH="$MOCK:$PATH" "$SCRIPT" -P -i -a json -b 3 -R mock:"$REMOTE/recovered"   -O retry=2 -O retry-delay=1 -O remote-fsync=no -O remote-verify=archive   "$DATA/source.tar.zst.part.aaaaaa"   3>"$TMP/recovery.jsonl" >/dev/null 2>"$TMP/recovery.err"
grep -q '"state":"retry-scheduled"' "$TMP/recovery.jsonl"
grep -q '"state":"retry-recovered"' "$TMP/recovery.jsonl"

# Permanent failure and retry exhaustion.
: >"$TMP/count"
set +e
ZSS_TEST_COUNTER="$TMP/count" ZSS_TEST_FAIL_MODE=always PATH="$MOCK:$PATH" "$SCRIPT" -P -i -a line -b 3 -n -R mock:"$REMOTE/exhausted"   -O retry=1 -O retry-delay=1 -O remote-fsync=no -O remote-verify=archive   "$DATA/source.tar.zst.part.aaaaaa"   3>"$TMP/exhausted.events" >/dev/null 2>"$TMP/exhausted.err"
status=$?
set -e
[ "$status" -ne 0 ]
grep -q 'ZSS-R-RETRY-SCHEDULED' "$TMP/exhausted.events"
grep -q 'ZSS-E-RETRY-EXHAUSTED' "$TMP/exhausted.events"
grep -q 'retry-exhausted' "$TMP/exhausted.events"

printf 'structured error event test passed for 4.2.1
'
