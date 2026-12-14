# bsd-arm64-zlib-cpu-features

FreeBSD and OpenBSD on ARM64 build zlib's ARMv8 CRC32 code, whose callers
expect `cpu_check_features()`. Define it for both platforms and use
`pthread_once` to read CRC32 and PMULL support through
`elf_aux_info(AT_HWCAP)`. Keep the portable CRC implementation when the
headers or capability bits are unavailable.

**Files:** `deps/zlib/cpu_features.c`
**Platforms:** FreeBSD and OpenBSD on ARM64
**Applies to:** Node.js 26.x, based on the v26.15.0 release source.
