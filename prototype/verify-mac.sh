#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ "$(uname -s)" = Darwin ] || { echo "Questa verifica richiede macOS e Xcode."; exit 1; }
xcodebuild -version
xcrun --sdk watchsimulator --show-sdk-version
xcrun --sdk watchos --show-sdk-version
command -v xcodegen >/dev/null || { echo "Serve XcodeGen. Con Homebrew usa brew install xcodegen"; exit 1; }
if [ "${1:-}" = "--bundled" ]; then
    test -f generated/aarch64-watchos.inc && test -f generated/engine.c && test -f generated/zig.h || { echo "Usa lo ZIP completo o rigenera con Zig."; exit 1; }
    xcodegen generate
else
    zig test core/engine.zig
    sh prepare.sh
fi
cc -Icore/include generated/engine.c core/check.c -o generated/check
./generated/check
for platform in "watchOS Simulator" watchOS; do
    xcodebuild -project Wotta.xcodeproj -scheme WottaWatch -configuration Debug \
        -destination "generic/platform=$platform" CODE_SIGNING_ALLOWED=NO build
done
echo "Build senza firma completate. Apri Wotta.xcodeproj per la prova su dispositivo."
