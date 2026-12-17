#!/bin/sh
set -eu
cd "$(dirname "$0")"
version=$(cat .zig-version)
test "$(zig version)" = "$version" || { echo "Serve Zig $version"; exit 1; }
mkdir -p generated
zig build-obj core/engine.zig -O ReleaseSmall -ofmt=c -femit-bin=generated/engine.c
for target in aarch64-watchos aarch64-watchos-ilp32 aarch64-watchos-simulator x86_64-watchos-simulator; do
    zig build-obj core/engine.zig -target "$target" -O ReleaseSmall -ofmt=c -femit-bin="generated/$target.inc"
done
lib=$(zig env | sed -n 's/^ *\.lib_dir = "\(.*\)",/\1/p')
cp "$lib/zig.h" generated/
if [ "$(uname)" = Darwin ]; then
    xcodegen generate
fi
