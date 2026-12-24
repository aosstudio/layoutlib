#!/usr/bin/env bash
set -euo pipefail
read -r version < locks/version
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+_r[0-9]+$ ]]
for component in common {x86_64,aarch64}-linux-{gnu,musl} aarch64-windows macos; do
    printf 'aosstudio-layoutlib-%s-%s.tar.zst\n' "$version" "$component"
done
