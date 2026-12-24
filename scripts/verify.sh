#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
dist=${1:?Supply the directory containing the release archives}
work=$(mktemp -d "$dist/.verify.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
bash scripts/assets.sh > "$work/all"
if (( $# == 2 )); then
    grep -Fx -- "$2" "$work/all" > "$work/files"
elif (( $# == 1 )); then
    mv "$work/all" "$work/files"
else
    exit 2
fi
while read -r file; do
    echo "Checking $file"
    dir="$work/$file"
    mkdir "$dir"
    tar -xf "$dist/$file" -C "$dir"
    case $file in
        *-common.tar.zst)
            unzip -tq "$dir/common/res.zip"
            unzip -tq "$dir/common/layoutlib.jar"
            unzip -p "$dir/common/layoutlib.jar" com/android/layoutlib/bridge/Bridge.class > /dev/null
            test -s "$dir/common/bridge-client/com/android/layoutlib/bridge/intensive/BridgeClient.java"
            for notice in layoutlib.jar layoutlib-conscrypt layoutlib-cronet layoutlib-perfetto accessibility-test-framework framework_res.jar; do
                test -s "$dir/common/notices/$notice.txt"
            done
            ;;
        *-linux-*.tar.zst)
            arch=x86_64
            machine='Advanced Micro Devices X86-64'
            if [[ $file == *-aarch64-linux-* ]]; then arch=aarch64; machine=AArch64; fi
            libc=libc.so.6
            if [[ $file == *-musl.tar.zst ]]; then libc="libc.musl-$arch.so.1"; fi
            for lib in "$dir"/native/{layoutlib_jni,libandroid_runtime}.so; do
                test -s "$lib.txt"
                readelf -h "$lib" | grep -F "$machine"
                readelf -d "$lib" | grep -F "Shared library: [$libc]"
            done
            ;;
        *-aarch64-windows.tar.zst)
            for lib in "$dir"/layoutlib-windows-arm64/{layoutlib_jni,libandroid_runtime}.dll; do
                test -s "$lib.txt"
                file "$lib" | grep -E 'PE32\+.*ARM64'
            done
            ;;
        *-macos.tar.zst)
            for host in aarch64-macos x86_64-macos; do
                arch=${host%-macos}
                test -s "$dir/$host/llvm-darwin.txt"
                test -s "$dir/$host/rust-standard-library.html"
                for lib in "$dir/$host"/{layoutlib_jni,libandroid_runtime}.dylib; do
                    test -s "$lib.txt"
                    file "$lib" | grep -F "Mach-O 64-bit ${arch/aarch64/arm64}"
                done
            done
            ;;
        *) exit 2 ;;
    esac
done < "$work/files"
