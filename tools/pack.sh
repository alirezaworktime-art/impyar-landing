#!/bin/bash
# tools/pack.sh <out-dir> [src] — packs theme/impyar (or <src>/impyar, for tests) into <out-dir>/landing-theme-<ver>.tgz for deploy/server/landing-deploy.sh and prints
# "<ver> <md5> <file>". Same bytes on every run (sorted names, fixed time and owner, gzip without a name/time), so the md5 names
# the theme files. Refuses when the Version in style.css and IMPYAR_VER in functions.php differ.
set -euo pipefail
B=$(cd "$(dirname "$0")/.." && pwd); OUT=${1:?usage: tools/pack.sh <out-dir> [folder that holds impyar/, default theme]}; SRC=${2:-$B/theme}
V=$(sed -n 's/^Version:[[:space:]]*\([0-9][0-9.]*\)[[:space:]]*$/\1/p' "$SRC/impyar/style.css" | tr -d '\r' | head -1)
F=$(sed -n "s/^define('IMPYAR_VER', '\([0-9.]*\)');.*/\1/p" "$SRC/impyar/functions.php" | tr -d '\r' | head -1)
[ -n "$V" ] && [ "$V" = "$F" ] || { echo "version in style.css ($V) and IMPYAR_VER in functions.php ($F) must be the same" >&2; exit 1; }
mkdir -p "$OUT"; f="$OUT/landing-theme-$V.tgz"
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --format=gnu -C "$SRC" -cf - impyar | gzip -9n > "$f"
echo "$V $(md5sum < "$f" | cut -d" " -f1) $f"
