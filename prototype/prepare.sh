#!/bin/sh
set -eu
cd "$(dirname "$0")"
test "$(zig version)" = 0.15.2 || { echo "Serve Zig 0.15.2"; exit 1; }
mkdir -p generated
zig build-obj core/engine.zig -O ReleaseSmall -ofmt=c -femit-bin=generated/engine.c
lib=$(zig env | sed -n 's/^ *\.lib_dir = "\(.*\)",/\1/p')
cp "$lib/zig.h" generated/
if [ "$(uname)" = Darwin ]; then
    xcodegen generate
fi
