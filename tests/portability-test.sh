#!/bin/sh
set -eu
ROOT=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
SCRIPT=$ROOT/src/zstd-splitter.sh
TMP=${TMPDIR:-/tmp}/zstd-splitter-portability.$$
trap 'rm -rf "$TMP"' 0 1 2 3 15
mkdir -p "$TMP"

make_path()
{
    bin=$1
    backend=$2
    mkdir -p "$bin"
    for command_name in tar split cat mkdir rm mv dirname basename mkfifo awk wc tr cmp readlink zstd stat sed date sleep grep mktemp uname sort df sync rmdir find route ip ping ssh sftp ifconfig
    do
        command_path=$(command -v "$command_name" 2>/dev/null || :)
        [ -z "$command_path" ] || ln -s "$command_path" "$bin/$command_name"
    done

    case $backend in
        shasum)
            ln -s "$(command -v shasum)" "$bin/shasum"
            ;;
        openssl)
            ln -s "$(command -v openssl)" "$bin/openssl"
            ;;
        sha256)
            ln -s "$(command -v openssl)" "$bin/openssl"
            cat >"$bin/sha256" <<'EOF_SHA256'
#!/bin/sh
[ "${1-}" = -q ] && shift
openssl dgst -sha256 "$@" | awk 'NR == 1 {print $NF}'
EOF_SHA256
            chmod +x "$bin/sha256"
            ;;
    esac

    rm -f "$bin/stat"
    cat >"$bin/stat" <<'EOF_STAT'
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
    chmod +x "$bin/stat"
}

for backend in shasum openssl sha256
do
    case $backend in
        shasum) command -v shasum >/dev/null 2>&1 || continue ;;
        openssl|sha256) command -v openssl >/dev/null 2>&1 || continue ;;
    esac

    case_root=$TMP/$backend
    case_bin=$case_root/bin
    make_path "$case_bin" "$backend"
    mkdir -p "$case_root/source/sub"
    printf '%s\n' "$backend" >"$case_root/source/data.txt"
    printf '%s\n' nested >"$case_root/source/sub/nested.txt"

    (
        cd "$case_root"
        PATH=$case_bin /bin/sh "$SCRIPT" -c -i -s 64 source >/dev/null
    )
    PATH=$case_bin /bin/sh "$SCRIPT" -v -i "$case_root/source.tar.zst.part.aaaaaa" >/dev/null
    PATH=$case_bin /bin/sh "$SCRIPT" -x -i -d "$case_root/restored" "$case_root/source.tar.zst.part.aaaaaa" >/dev/null
    cmp "$case_root/source/data.txt" "$case_root/restored/source/data.txt"
    cmp "$case_root/source/sub/nested.txt" "$case_root/restored/source/sub/nested.txt"
done

printf 'portability backend test passed\n'
