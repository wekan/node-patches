# freebsd-postject-elf

Allow the Node.js single-executable resource loader to look up ELF notes on
FreeBSD. FreeBSD provides `dl_iterate_phdr` and native ELF typedefs in
`<link.h>`. Use those types to read the resource embedded by the build host.

**Files:** `deps/postject/postject-api.h`

**Applies to:** Node.js 26.x, based on the v26.15.0 release source.
