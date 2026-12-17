// Zig 0.17 emits ABI checks for the target used during C generation.
#if defined(__x86_64__)
#include "../generated/x86_64-watchos-simulator.inc"
#elif defined(__APPLE_EMBEDDED_SIMULATOR__)
#include "../generated/aarch64-watchos-simulator.inc"
#elif defined(__ILP32__)
#include "../generated/aarch64-watchos-ilp32.inc"
#else
#include "../generated/aarch64-watchos.inc"
#endif
