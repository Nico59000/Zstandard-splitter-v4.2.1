#!/bin/sh
set -eu
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
SCRIPT=$ROOT/src/zstd-splitter.sh
TMP=${TMPDIR:-/tmp}/zstd-splitter-mock-network.$$
MOCK=$TMP/bin
REMOTE_BIN=$TMP/remote-bin
REMOTE=$TMP/remote
DATA=$TMP/data
trap 'rm -rf "$TMP"' 0 1 2 3 15
mkdir -p "$MOCK" "$REMOTE_BIN" "$REMOTE" "$DATA/source/sub"

for command_name in sh tar split cat mkdir rm mv dirname basename mkfifo awk wc tr cmp readlink zstd stat uname df sort find rmdir sync
 do
    command_path=$(command -v "$command_name" 2>/dev/null || :)
    [ -z "$command_path" ] || ln -s "$command_path" "$REMOTE_BIN/$command_name"
 done
ln -s "$(command -v shasum)" "$REMOTE_BIN/shasum"
rm -f "$REMOTE_BIN/stat"
cat >"$REMOTE_BIN/stat" <<'EOF_STAT'
#!/bin/sh
case ${1-} in
    -c) exit 1 ;;
    -f)
        [ "${2-}" = %z ] || exit 1
        shift 2
        wc -c <"$1" | awk '{print $1}'
        ;;
    *) exit 1 ;;
esac
EOF_STAT
chmod +x "$REMOTE_BIN/stat"

cat >"$MOCK/ssh" <<'PYSSH'
#!/usr/bin/env python3
import os, subprocess, sys
env = os.environ.copy()
remote_path = env.get('ZSS_MOCK_REMOTE_PATH')
if remote_path:
    env['PATH'] = remote_path
raise SystemExit(subprocess.call(['/bin/sh','-c',sys.argv[-1]], stdin=sys.stdin, stdout=sys.stdout, stderr=sys.stderr, env=env))
PYSSH
cat >"$MOCK/sftp" <<'PYSFTP'
#!/usr/bin/env python3
import os, shlex, shutil, sys
args=sys.argv[1:]; batch=None; i=0
while i < len(args):
    if args[i] == '-b': batch=args[i+1]; i += 2
    elif args[i] in ('-B','-R','-l','-P','-i','-J','-o'): i += 2
    else: i += 1
if not batch: raise SystemExit(2)
for raw in open(batch, encoding='utf-8'):
    p=shlex.split(raw.strip())
    if not p: continue
    cmd=p[0]; j=1
    if j < len(p) and p[j] == '-a': j += 1
    src,dst=p[j],p[j+1]
    os.makedirs(os.path.dirname(dst) or '.', exist_ok=True)
    shutil.copyfile(src,dst)
PYSFTP
chmod +x "$MOCK/ssh" "$MOCK/sftp"

printf 'alpha\n' >"$DATA/source/a file.txt"
printf 'beta\n' >"$DATA/source/sub/b.txt"
"$SCRIPT" -c -i -s 16K "$DATA/source" >/dev/null

ZSS_MOCK_REMOTE_PATH=$REMOTE_BIN PATH="$MOCK:$PATH" \
    "$SCRIPT" -Q portability -R mock:"$REMOTE" >/dev/null

ZSS_MOCK_REMOTE_PATH=$REMOTE_BIN PATH="$MOCK:$PATH" \
    "$SCRIPT" -P -i -p line -u 3 -R mock:"$REMOTE" -O remote-fsync=no -O remote-verify=archive \
    "$DATA/source.tar.zst.part.aaaaaa" 3>"$DATA/push.progress" >/dev/null
grep -q '[[:space:]]upload[[:space:]]' "$DATA/push.progress"
grep -q '[[:space:]]remote-publish[[:space:]]' "$DATA/push.progress"

BUNDLE=$REMOTE/source.tar.zst.bundle
test -f "$BUNDLE/source.tar.zst.manifest.sha256"
mkdir -p "$DATA/pulled"
ZSS_MOCK_REMOTE_PATH=$REMOTE_BIN PATH="$MOCK:$PATH" \
    "$SCRIPT" -G -i -p line -u 3 -R mock:"$BUNDLE/source.tar.zst.part.aaaaaa" \
    -d "$DATA/pulled" -O remote-fsync=no 3>"$DATA/pull.progress" >/dev/null
grep -q '[[:space:]]download[[:space:]]' "$DATA/pull.progress"
"$SCRIPT" -v -i "$DATA/pulled/source.tar.zst.part.aaaaaa" >/dev/null
printf 'mock SSH/SFTP portability integration test passed\n'
