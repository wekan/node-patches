# bsd-arm64-openssl-config

Makes Node's bundled OpenSSL build for OpenBSD arm64 (and any other BSD on
arm64, including NetBSD).

Node ships OpenSSL pre-configured per platform under
`deps/openssl/config/archs/`, and two things choose which one a build uses:

- the source lists, `openssl_asm.gypi` and `openssl_no_asm.gypi`, by gyp
  `target_arch` and `OS`. arm64 has an entry for Linux, Android, OpenHarmony,
  macOS and Windows only; every other arm64 OS falls through to the last entry,
  which is **linux-x86_64**. An OpenBSD arm64 build therefore compiled
  `crypto/bn/asm/x86_64-gcc.c` and failed on its x86-64 inline assembly
  ("invalid output constraint '=a' in asm").
- 31 dispatcher headers in `deps/openssl/config/` (`bn_conf_no-asm.h`,
  `configuration_no-asm.h`, ...), which pick the platform's headers from the
  compiler's macros. For a BSD on aarch64 nothing matched and they fell back to
  the 32-bit **linux-elf** configuration.

The builds for openbsd-arm64 and netbsd-arm64 are configured `--openssl-no-asm`, so no assembly
of any flavour is involved, and this patch points both at OpenSSL's portable C
configuration for aarch64, `linux-aarch64/no-asm`:

- `openssl_no_asm.gypi` and `openssl-cl_no_asm.gypi`: select the portable
  AArch64 sources for both the library and the CLI on FreeBSD, OpenBSD
  and NetBSD;
- the CLI links against libc for `dlopen` on NetBSD, which has no separate
  `libdl`;
- each `*_no-asm.h` dispatcher: a `(__FreeBSD__ || __OpenBSD__ || __NetBSD__)
  && __aarch64__` branch, before the Windows x64 entry, including the header the
  Linux aarch64 branch of that same file includes.

The no-asm C sources and headers carry nothing Linux-specific that OpenBSD
lacks (dlfcn for DSOs, no assembly). The ARM64 entries use context outside the NetBSD x86 patch hunks so both
patches apply in the same build.
