#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C TZ=UTC
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
component=${1:?Missing component}
run=${2:?Missing build directory}
archive=${3:?Missing output archive}
read -r epoch < "$root/locks/layoutlib-source-date-epoch"
tar=tar
if [[ $(uname -s) == Darwin ]]; then tar=gtar; fi
case $component in
    common) members=(common) ;;
    native|*-linux-*) members=(native) ;;
    windows-arm64) members=(layoutlib-windows-arm64) ;;
    macos) members=(aarch64-macos x86_64-macos) ;;
    *) exit 2 ;;
esac
temporary=$(mktemp "${archive}.XXXXXXXX")
trap 'rm -f -- "$temporary"' EXIT
"$tar" --format=gnu --sort=name --mtime="@$epoch" --owner=0 --group=0 --numeric-owner \
    --mode='u+rwX,go=rX' -C "$run" -cf - "${members[@]}" |
    zstd -q -f -T2 -o "$temporary"
chmod 644 "$temporary"
mv -f -- "$temporary" "$archive"
