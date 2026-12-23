#!/usr/bin/env bash
set -euo pipefail
case $(uname -s) in
    Linux) platform=x64_linux ;;
    Darwin) platform=aarch64_mac ;;
    *) exit 2 ;;
esac
read -r digest archive url < <(awk -v platform="$platform" '$2 ~ platform' locks/jdk.tsv)
mkdir -p out
PYTHONPATH=build-common/python "${PYTHON:-python3}" -c '
from pathlib import Path
import sys
from build_common.fetch import fetch_verified
fetch_verified(Path(sys.argv[1]), sys.argv[2], sys.argv[3])
' "out/$archive" "$url" "$digest"
mkdir -p out/jdk
tar -xf "out/$archive" -C out/jdk --strip-components=1
