# Platforms

Node.js binaries built from upstream + these patches, at these platforms:

- [Releases](https://github.com/wekan/node-patches/releases)
- [Upstream Node.js](https://github.com/nodejs/node)
- [How WeKan consumes them](https://github.com/wekan/wekan)
- [Design docs](docs/Design/Directory-structure.md)

Each build applies its platform's patch sections onto a **shallow, single-branch**
clone (`--depth 1 --single-branch`) of the newest upstream Node.js **release** — the
newest `v<MAJOR>.x` tag (`MAJOR` from [`node-major.txt`](node-major.txt)), never a
branch head or a commit between releases, and with no git history behind the tag.
What was cloned for the current line:

| Upstream | Branch | Tag | Commit |
|----------|--------|-----|--------|
| [nodejs/node](https://github.com/nodejs/node) | v26.x | [v26.9.0](https://github.com/nodejs/node/releases/tag/v26.9.0) | [`b469d3fd9401ecbd5de334f4b7043dd0286e4a7b`](https://github.com/nodejs/node/commit/b469d3fd9401ecbd5de334f4b7043dd0286e4a7b) |

Each release's own notes repeat this table for the exact version it carries, filled
in by the build from the tag it cloned.

<details>
<summary>Version</summary>

- Patches are organised by **platform**, not by version: a common `dist/all/` section
  plus family/platform sections (`ia32/`, `arm/`, `s390x/`, `mac/`, `win32/`, `android/`). Every
  build applies `dist/all` plus the sections the apply-map assigns its target. See
  [dist/README.md](dist/README.md).
- Each patch is a `*.patch` file with a `*.sha256sum` (the checksum of the patch file)
  and a `*.md` (what the patch does). The build clones upstream at the release tag,
  verifies each checksum, and applies the patch.
- The upstream version is resolved at build time — the newest `v<MAJOR>.x` release —
  so the sections carry forward across upstream releases without editing.
- The binaries a release carries are named `node-<platform>` (`node-<platform>.exe`
  on Windows), each with a `node-<platform>.sha256sum`. A release accumulates
  binaries — a rebuilt platform clobbers its own asset and leaves the rest alone.
- The platforms: `i386`, `armv6`, `armhf`, `armv7`, `loong64`, `x64`,
  `arm64`, `x64-musl`, `arm64-musl`, `ppc64le`, `s390x`, `riscv64`, `win64`, `win-arm64`, `win32`,
  `mac-x64`, `mac-arm64`, `freebsd-x64`, `freebsd-arm64`, and for Android/Termux
  `android-arm64`, `android-armv7`, `android-x64`, `android-x86`.

</details>

# TODO Later

<details>
<summary>Carried to a future release.</summary>

Investigated but not finished, with findings recorded for whoever picks them up
next. Entries that have since been done are removed from this list as they are
handled (their commits carry the short description and link).

<details>
<summary>Temporal on Android</summary>

- Build Node's Rust crates for both halves of an Android cross build: the
  build machine's triple for V8's host tools (i686 for the 32-bit targets) and
  the Android triple for the binary, two `cargo rustc --target` runs instead of
  the one `deps/crates/crates.gyp` makes, so Android gets `Temporal` too.

</details>

</details>

# Upcoming node-patches release

- [Stop remaining 32-bit NetBSD build processes before saving a checkpoint](https://github.com/wekan/node-patches/commit/2ef00ba3f0c1e22b7f445c9c4af681419fa42d63). Thanks to xet7.
  ARMv6 and ARMv7 builds could lose a stage when the workspace stayed busy
  after gmake stopped at the deadline.
- [Add a Setup menu and `git-pull` and `git-push` commands to both build scripts](https://github.com/wekan/node-patches/commit/6a521f49b5f886a0a21adc77075010044605018f). Thanks to xet7.

# v26.15.1 2026-12-21 node-patches release

- [Fix Node.js v26.15.1 upstream release auditing](https://github.com/wekan/node-patches/commit/f41718669209b6e5a0a8bc294b7d7251fa4361fc). Thanks to xet7.
  Re-record the official v26.15.1 source and keep known URLs tied to their
  exact source file. The live Release All run was blocked before cloning by
  the stale upstream URL baseline; the patches themselves apply cleanly.

- [Fix NetBSD ARM build failures](https://github.com/wekan/node-patches/commit/9d159b910c1fae6b14f16f7d04183186216f9c3e). Thanks to xet7.
  ARMv6 and ARMv7 wait up to a minute for the workspace mount to become
  idle after a build checkpoint. ARM64 now links zlib's CPU feature
  function and uses the portable CRC implementation. In a NetBSD 10.1
  AArch64 guest, the original v26.15.0 zlib sources failed to link with
  undefined references to `cpu_check_features`. The patched sources linked,
  and both `crc32` and `crc32_z` returned the expected checksum with the
  ARM CRC32 and PMULL paths disabled. The full Node.js release build still
  needs verification.

- [Resume FreeBSD ARM64 Node builds across CI stages](https://github.com/wekan/node-patches/commit/96760ce17afcbb38a32707f7154d6208798f181d). Thanks to xet7.
  The emulated build saves its workspace before the job limit and resumes
  in an identical FreeBSD VM. The finished binary still needs the PIE
  check and native runtime smoke test before it is eligible for release.
- [Test the FreeBSD stage handoff](https://github.com/wekan/node-patches/commit/c5dc184948928ce7a69b27a317a6ef4862e3e12c)
  and [verify restored timestamps](https://github.com/wekan/node-patches/commit/c4479f29728865ff244d706fc21742d8fc7b4903).
  The local checks cover stopping at the deadline, resuming without
  configure, removing the partial marker, and preserving object timestamps.


# v26.15.0 2026-12-14 node-patches release

- [Select the no-assembly OpenSSL CLI on BSD ARM64](https://github.com/wekan/node-patches/commit/963b0fe37de73f67355a69cd2b0ad4eb9d5da875). Thanks to xet7.
  The CLI uses the same AArch64 source configuration as the OpenSSL
  library. NetBSD links without a separate libdl. Patch ordering and
  selector checks passed against Node.js v26.15.0 source.

- [Read embedded single-executable resources on FreeBSD](https://github.com/wekan/node-patches/commit/97ad5514e4bfeb9d80592e4b159b72b4f759344d). Thanks to xet7.
  Node.js v26.15.0 loaded a WeKan single-file application on FreeBSD 14.5
  ARM64. The runtime smoke tests passed before embedding.

- [Fix the zlib link on FreeBSD ARM64](https://github.com/wekan/node-patches/commit/c3576148f8aa431deae834dcf68843504341d155). Thanks to xet7.
  The shared BSD ARM64 patch detects CRC32 and PMULL with `elf_aux_info` on
  FreeBSD and OpenBSD. Node.js v26.15.0's bundled OpenSSL CLI linked and ran on
  FreeBSD 14.5 ARM64.

- [Build Node.js for FreeBSD ARM64](https://github.com/wekan/node-patches/commit/447925fc1bd8ce3c40a12bbd88b5784ff4da300a). Thanks to xet7.
  The release workflow compiles in an AArch64 FreeBSD VM using the BSD ARM64
  OpenSSL configuration and runs the Node.js smoke test before artifact upload.

- [Use CPU targets with lock-free V8 atomics on NetBSD ARMv6 and i386](https://github.com/wekan/node-patches/commit/1708f5f3edd91c8725e17e6aa58b8afc51dd118f). Thanks to xet7.
  The ARMv6 build targets the Raspberry Pi ARM1176 CPU, and i386 targets i686.
  Both pass the flags to the target and snapshot-tool builds.

**In short:** The release workflow adds **NetBSD ARM64, i386, ARMv6 and ARMv7** with resumable builds.
**musl** builds for x64 and arm64 join the release, for WeKan's
Docker image. The staged **openbsd-arm64** build resumes each stage where the
last one stopped instead of compiling the same objects again, both **OpenBSD**
builds compile again after that change had stopped GNU make, the **mac-x64**
build gets the time a 4-CPU Intel runner needs to finish, and **Cancel
workflow** stops the staged build. A **finished** staged build is now published
instead of being saved as unfinished again.

This release adds the following feature:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/474f5a9c8077182a21dea832510581a88b3b57dc">Stop active builds before dispatching a release</a>. Thanks to xet7.</summary>

Release All and Release All Missing wait for active builds to stop before
dispatching the new run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/ba932893ebdcfed930ab0fcab2bafabe50acc368">Replace duplicate release builds and stop active builds</a>. Thanks to xet7.</summary>

Release runs replace older runs for the same release. The build menu
can cancel active build workflows in this repository.

</details>

This release fixes the following bugs:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/499126e65f114b1b70bbe2e2c7a77a9868913c56">Pass the release audit with build cancellation enabled</a>. Thanks to xet7.</summary>

The source audit allows the exact GitHub Actions run link printed by the
stop-builds command.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/ce6e85ab454fca0e031f34113235ca0490242d7b">Fix 32-bit NetBSD compiler and linker flags</a>. Thanks to xet7.</summary>

ARMv6 and ARMv7 set explicit FPU flags. The 32-bit NetBSD link commands
put the static atomic runtime after the objects that reference it.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/44285504629782b8bfb54bed285228765bf9b154">Fix NetBSD ARM64 patching and 32-bit package TLS</a>. Thanks to xet7.</summary>

The BSD ARM64 OpenSSL patch applies after the NetBSD x86 patch. The
i386, ARMv6 and ARMv7 chroots populate the NetBSD certificate store
before using pkg_add over HTTPS.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/fd9d5e8be0adc89a4769ed30209dceb4769524ce">Fix the release preflight for NetBSD downloads</a>. Thanks to xet7.</summary>

Release All and Release All Missing share a source audit. The audit now
allows the exact NetBSD archive and pkgsrc download paths in the NetBSD
build script. Other files and paths remain subject to the URL audit.

</details>

This release adds the following new features:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/611632896c1cf9b2d21ff970d28897d7d95b4cd9">Add Node.js builds for NetBSD i386, ARMv6 and ARMv7</a>. Thanks to xet7.</summary>

Build in matching NetBSD 10.1 32-bit userlands with pkgsrc GCC 14,
Python, GNU make, Bash, OpenSSL and libatomic. The build reuses the
resumable BSD workflow and checks the target ABI before publishing a
binary and SHA-256 file.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/80653f4">node-x64-musl and node-arm64-musl, built in Alpine, for WeKan's Docker image</a>. Thanks to xet7.</summary>

Every one of the WeKan image's scanner findings is in glibc and the GCC
runtime (Artifact Hub, WeKan v13.33: 42, none with a Debian fix), which the
glibc Node.js needs. Both musl builds run natively inside `alpine:3.22` on a
runner of their own CPU, and run `tests/runtime-smoke.sh` there, since a musl
binary does not start on the glibc runner; the smoke test now also checks
that a `-musl` binary is that CPU and runs on no glibc. They take the common
patch set. `tests/workflow-logic.sh` checks they are in the matrix, the
release notes and release-all-missing.yml, built and smoke-tested in Alpine,
and never built on the glibc runner.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/491ecc75d85ce1a8e22f8666e8cbe241df645f26">Build Node.js for NetBSD ARM64 in resumable stages</a>. Thanks to xet7.</summary>

The NetBSD 10.1 AArch64 guest builds with pkgsrc GCC 14 and the BSD ARM64
OpenSSL configuration. The workflow resumes from saved object files when a
stage reaches its deadline. A completed build checks the OS, CPU and runtime
inside the guest before it uploads `node-netbsd-arm64` and its SHA-256 file.
The release notes and missing-asset recovery include the new target.

</details>

and updates the following dependencies:

- [vmactions/openbsd-vm 1.4.8 → 1.4.9](https://github.com/wekan/node-patches/commit/53b2510),
  in the build and every resume stage. It adds OpenBSD 8.0 as the VM's default;
  both OpenBSD jobs keep release 7.8. Thanks to xet7.
- [vmactions/freebsd-vm 1.5.9 → 1.6.0](https://github.com/wekan/node-patches/commit/1e3f2ee),
  the same commit WeKan's BSD bundles now build their native modules in
  (wekan/wekan#6907). It moves the 15.x images from a ZFS to a UFS root; the
  14.3 image used here is unchanged. Thanks to xet7.

and fixes the following bugs:

- Fix Node.js v26.15.0 builds blocked by the upstream source audit. Allow
  the reviewed GNU Libtool license and help links, OpenSSL's C language
  reference, and simdjson's Zmij attribution only in their source files.
  Thanks to xet7.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6e52b9f5abfb61aaa1e0829eb19af66ee5ac1d1c">Fix Windows linking and Debian package setup in GitHub Actions</a>. Thanks to xet7.</summary>

Windows x64 and ARM64 link the SDK synchronization library required by
Rust-backed Temporal. The i386 and ARM Debian build containers use the
runner's network and retry package downloads. Failed package index updates
stop the job before package installation.
The i386, armv6, armhf and armv7 jobs also resolve the Debian mirror on
the runner and pass its IPv4 address to Docker. [DNS fix](https://github.com/wekan/node-patches/commit/bf27da8165d936ac66fdd7666a3d0e0d0cfc784d).
Run #44 then hit a socket error in the 32-bit image. Its four build jobs
now run without Docker's default seccomp profile, and i386 stops at a
failed package update. [Workflow fix](https://github.com/wekan/node-patches/commit/e029b61073f66f6948c24f29cfe3f9df3015c83f).

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/1d9326f">Allow reviewed v26.14.0 upstream references</a>. Thanks to xet7.</summary>

Record 22 exact URL matches in their 14 upstream source files. The full
v26.14.0 source passes the release audit with these scoped entries.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/8b926c8">Refresh checks for Node.js v26.14.0</a>. Thanks to xet7.</summary>

Scope the upstream Clang citation to its exact URL in configure.py. Refresh
the Windows x86 patch for the new Perfetto option and give the host-side
OpenBSD zlib compile test the target libc declaration.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/adc748d">A finished staged openbsd-arm64 build is published, not saved as partial again</a>. Thanks to xet7.</summary>

v26.13.0's openbsd-arm64 linked `node` and passed runtime-smoke in stage 11,
yet stages 11 to 14 were each saved as partial and the run ended "still not
built after stage 14". The `.stage-partial` marker travelled in the saved
workspace: the VM build removed it inside the VM, but the copy back never
deletes a file on the runner. The archive is now saved without it, and a
resume removes it after restoring, so only the current stage's deadline can
mark a build unfinished. `tests/save-build-stage.sh` checks both halves.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/e5e3e0e">openbsd-arm64 resumes each stage where the last one stopped, with two more stages</a>. Thanks to xet7.</summary>

v26.12.1's openbsd-arm64 ran all twelve five-hour stages and stopped at
`node_main.o`, just before the link. Every stage began by running the libffi
header, inspector protocol and torque generators again and compiling the same
78 objects again: gyp writes an action with several outputs as a
`<hash>.intermediate` stamp declared `.INTERMEDIATE`, which make deletes when it
exits, and the stamp depends on the phony `FORCE_DO_CMD`, so the next make
counts every input as newer. `releases/build-openbsd.sh` now adds `.SECONDARY:`
to `out/Makefile`, which keeps the stamps; a changed input still regenerates.
Stages 13 and 14 give the link and the snapshot room.
`tests/workflow-logic.sh` runs the script's lines against a gyp-pattern
Makefile and checks the chain runs to stage 14.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/bfe7741">OpenBSD builds compile again: only gyp's action stamps are .SECONDARY</a>. Thanks to xet7.</summary>

The bare `.SECONDARY:` the entry above appended to `out/Makefile` makes every
target secondary, and with Node's makefiles GNU make then never ran a command:
openbsd-x64, which is not staged, printed nothing after `gmake -C out` for its
whole 340 minutes and was cancelled at its timeout (v26.12.1's built in 78), and
every openbsd-arm64 stage compiled nothing. On v26.13.0's `out/Makefile`, GNU
make 4.4.1's `gmake -n` answers in a second without the line and had printed
nothing after ten minutes with it. `build-openbsd.sh` now names the five stamps
it reads from gyp's `.mk` files and removes the bare line from a stage saved
with it. `tests/workflow-logic.sh` pins the named form, that no bare line is
written, and that the stamps are still kept on a gyp-shaped makefile.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/0b24208">mac-x64 may run 360 minutes, as the 4-CPU Intel runner needs</a>. Thanks to xet7.</summary>

v26.12.1's mac-x64 build was cancelled at its 240-minute timeout on
macos-15-intel. It had compiled 4,682 objects, with v8_initializers at 292 of
295, so only mksnapshot and the link were left. It now has the 360-minute
runner ceiling, like the other builds that ran over their limit.
`tests/workflow-logic.sh` fails when mac-x64 has 240 minutes or fewer.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/47759ba">Cancel workflow stops the openbsd-arm64 resume stages</a>. Thanks to xet7.</summary>

Cancelling a run re-evaluates the `if:` of every running job, and a job whose
`if:` is still true is not cancelled. The eleven `openbsd_arm64_stage_*` jobs
had `always()`, so a cancelled run kept compiling in its current stage and
still started the later ones, each up to five hours. They now have
`!cancelled()`: a failed stage still lets the next one run, and a cancelled
run skips them. `publish` keeps `always()`, so the notes are still written for
what was attached before the cancel. `tests/workflow-logic.sh` fails on a long
job with `always()` in its `if:`.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/f4e3124">Every job that runs after a cancel has a timeout of its own</a>. Thanks to xet7.</summary>

`publish` and release-all-missing's `done` run on `always()`, which Cancel
workflow does not stop, and had no `timeout-minutes`, so a hung `gh` call could
keep a cancelled run going for GitHub's six-hour default. They now have 30 and
15 minutes. `tests/workflow-logic.sh` fails on a job on `always()` that is a
reusable workflow or has no timeout of 60 minutes or less.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/ab3e7af">The upstream Node.js clone is tried four times</a>. Thanks to xet7.</summary>

v26.13.1's mac-arm64 build died 13 seconds in, when GitHub answered the public
clone of nodejs/node with an authentication prompt ("could not read Username
... Device not configured"). The clone now runs without a terminal prompt and
is tried up to four times, 20, 40 and 60 seconds apart. android-armv7 of the
same run lost its runner after 49 minutes with no step started and no log; both
platforms were built by the Release All Missing run of 2026-11-16.
`tests/workflow-logic.sh` runs the workflow's own loop against a fake git: two
refusals are retried, and four fail the step.

The [December 9 Release All run](https://github.com/wekan/node-patches/actions/runs/48281231783)
verified that the mac-arm64 and android-armv7 runners both cloned v26.15.0
and reached the upstream source audit. The audit blocked the builds before
compilation. The [source policy fix](https://github.com/wekan/node-patches/commit/5af72299d24af6d2b3bc84a9c535dc66619fd09d)
addresses those findings.

</details>

Thanks to above GitHub users for their contributions and translators for their translations.

# v26.12.1 2026-10-21 node-patches release

**In short:** **node-i386** is linked as a non-PIE and **node-freebsd-x64** as
a PIE, so that Node.js can inject a single executable application into both,
the two **OpenBSD** builds that v26.12.0 could not finish build again, and
the builds move to Node.js **v26.12.1**.

This release updates the following dependency:

- [vmactions/freebsd-vm 1.5.5 → 1.5.9](https://github.com/wekan/node-patches/commit/ec4e188),
  the commit WeKan's `bsd.yml` uses, so both build in the same FreeBSD VM.
  Thanks to xet7.

and fixes the following bugs:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/7b134b4">Build Node.js v26.12.1: new source baseline, and a release with no binary says so</a>. Thanks to xet7.</summary>

Every build of v26.12.1 stopped at the source audit, whose URL baseline was
from v26.12.0. The 12 new URLs are in undici 8.12.2: the homepage and
repository of its vendored milo parser in two `Cargo.toml` files and a
`package.json`, and RFC 9111, RFC 9659 and Subresource Integrity references in
comments. None is fetched and no telemetry keyword is new. The baseline is
re-recorded from the v26.12.1 tag (commit bc2e01dcf6ac, 17,679 files).
`tests/patches-apply.sh` passes on v26.12.1 for every section.

With no binary on the release, the publish job then ended "Process completed
with exit code 1" and said nothing. Its asset filter's `grep -v` passed no
line and, under pipefail, ended the step before the check that reports that
every build failed and removes the empty release. The grep now may pass
nothing. `tests/workflow-logic.sh` runs the filter on an empty release and
fails it without the fix.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/ab1542d">node-i386 is a non-PIE and node-freebsd-x64 a PIE, so a single executable can be injected</a>. Thanks to xet7.</summary>

Node.js injects a single executable application with LIEF, which needs room
for one more ELF program header. WeKan v12.51's single files failed on both:

- **i386:** Debian's gcc made a PIE. LIEF does not adjust its 1,524 R_386_32
  relocations when it shifts a PIE, and `--build-sea` stopped with
  `std::bad_alloc`. It is linked `-no-pie` now, as nodejs.org links Linux.
- **freebsd-x64:** FreeBSD's cc made a non-PIE, and lld gave it two bss-like
  segments, which LIEF cannot add a segment to ("Failed to relocate ELF
  program headers"). It is built `-fPIE -pie` now.

Each build checks the ELF type it produced. `tests/freebsd-build.sh` runs the
FreeBSD step with a non-PIE default and fails it without the PIE flags, and
`tests/workflow-logic.sh` pins the i386 flags and the check.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/ac5834c">OpenBSD x64 builds its bundled OpenSSL from the sources that match its headers</a>. Thanks to xet7.</summary>

The v26.12.0 openbsd-x64 build stopped linking `openssl-cli` with
"undefined symbol: engine_load_devcrypto_int". OpenSSL's headers send
`__OpenBSD__` to BSD-x86_64, which leaves the `/dev/crypto` engine on. The gyp
source lists named only `freebsd`, so OpenBSD compiled the linux-x86_64
sources, which have no `e_devcrypto.c`. The new
`dist/openbsd/openbsd-openssl-config.patch` gives `openbsd` the BSD entries,
as `netbsd-openssl-config` does for NetBSD. `tests/patches-apply.sh` now
checks, for every BSD x64 build, that the sources and the headers name the
same configuration.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/b491cbf">OpenBSD x64 compiles its bundled OpenSSL without the /dev/crypto engine</a>. Thanks to xet7.</summary>

With BSD-x86_64's sources, the openbsd-x64 build then compiled
`engines/e_devcrypto.c` and failed with "incomplete definition of type
'session_op_t'": OpenBSD's kernel has no `/dev/crypto` ioctl interface. The
same patch now defines `OPENSSL_NO_DEVCRYPTOENG` and drops `e_devcrypto.c`
from `openssl.gyp`'s openssl target on OpenBSD, as OpenSSL's
`no-devcryptoeng` does. `tests/patches-apply.sh` checks it for openbsd-x64.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/7a0c804">OpenBSD builds no second ns_* beside c-ares, and zlib's CPU check on arm64</a>. Thanks to xet7.</summary>

- **openbsd-x64** then stopped in `src/cares_wrap.h`: "redefinition of
  '__ns_class'". The OpenBSD ports hunk that defines the `ns_*` enums is for
  the system c-ares that ports links. Node's bundled c-ares defines them in
  `ares_nameser.h`, so the hunk now applies only under
  `CARES_HAVE_ARPA_NAMESER_H`.
- **openbsd-arm64** stopped linking with "undefined symbol:
  cpu_check_features". zlib's `cpu_features.c` defines that function for no
  OpenBSD. The new `dist/openbsd/openbsd-zlib-cpu-features.patch` adds an
  OpenBSD aarch64 branch, which reads CRC32 and PMULL with `elf_aux_info()`
  where it exists and otherwise leaves them off.

`tests/patches-apply.sh` checks both for the two OpenBSD builds, and fails
without these patches.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/04b80d2">A staged build saves its workspace outside it, so tar no longer sees it change</a>. Thanks to xet7.</summary>

Every openbsd-arm64 stage of v26.12.0 stopped at its deadline with "tar: .:
file changed as we read it". The archive was created inside the directory
that tar was reading, so nothing was saved and stages 2-6 had nothing to
resume. The archive is now written to `RUNNER_TEMP` and moved in when it is
complete. `tests/save-build-stage.sh` saves and restores a 3,000-file
workspace and checks its timestamps.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/903c56b">openbsd-arm64 has eleven resume stages, and every stage saves at its deadline</a>. Thanks to xet7.</summary>

v26.12.0's stage 6, the last, was still compiling V8 when GitHub cancelled
it at the job limit. The aarch64 VM is emulated on an amd64 runner, so a V8
file takes about 1.5 minutes. The last stage had no deadline, so its five and
a half hours were lost with nothing saved. Stages now run to 12, and every
stage, the last too, stops in time and saves. A last stage that is still not
done fails and says so. `tests/workflow-logic.sh` checks the chain.

</details>

Thanks to above GitHub users for their contributions and translators for their translations.

# v26.12.0 2026-10-15 node-patches release

**In short:** Node.js for **OpenBSD** (amd64, arm64, built on OpenBSD 7.8)
and **NetBSD** (amd64), from the patch sets OpenBSD ports and pkgsrc keep,
adapted to Node 26, and the builds move to Node.js **v26.12.0**.

This release adds the following new features:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/4cd7730">Build Node.js for OpenBSD amd64/arm64 and NetBSD amd64</a>. Thanks to xet7.</summary>

Node.js releases neither, so the OS packagers' patch sets are carried, adapted
to Node 26 and applied after `dist/all`:

- `dist/openbsd`: OpenBSD ports' `lang/node` set. It had 52 patches for Node
  24.21.0; 37 are carried for an amd64/arm64 build with bundled dependencies,
  one hunk re-placed by hand, and the rest are already upstream or not needed.
- `dist/netbsd`: pkgsrc's `lang/nodejs` set, which is already at 26.11.1.

Each builds natively in a commit-pinned VM, as FreeBSD does:

- **OpenBSD:** with base Clang, on a filesystem mounted `wxallowed`, because
  `mksnapshot` runs the code it generates.
- **NetBSD:** with pkgsrc's GCC 14 and libstdc++ linked in, and `paxctl +m` on
  the snapshot tools and on `node`.

Each binary runs `tests/runtime-smoke.cjs` in its VM, which checks that it
reports that BSD and CPU. `tests/patches-apply.sh` applies both sets to
v26.11.1, and `tests/workflow-logic.sh` pins the VM actions and both build
steps. WeKan's BSD bundles (wekan/wekan `bsd.yml`) use these binaries in the
first release that has them.

</details>

and fixes the following bugs:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/2fcca90">Build Node.js v26.12.0: new source baseline, two NetBSD hunks now upstream</a>. Thanks to xet7.</summary>

Every build of v26.12.0 stopped at the source audit, whose URL baseline was
from v26.11.1. The 11 new URLs are references in comments of the newer
vendored simdjson, a 127.0.0.1 connection in an http2 benchmark, and the ICU
KEYS download in the maintainer-only `update-icu.sh`; none is in the binary
and no telemetry keyword is new. The baseline is re-recorded from the
v26.12.0 tag (commit 26e72d85a611, 17,646 files).

NetBSD would have failed next: v26.12.0 itself accepts Python 3.15 in
`configure` and includes `<limits.h>` in V8's `memcopy.h`, so those two hunks
of `netbsd-pkgsrc.patch` no longer applied and are removed.
`tests/patches-apply.sh` passes on v26.12.0 for every section.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/bdbd22e">OpenBSD's openssl-cli links without -ldl</a>. Thanks to xet7.</summary>

Past the cpu.cc fix, both OpenBSD builds stopped linking OpenSSL's command line
tool: "unable to find library -ldl". OpenBSD's `dlopen` is in libc, and the
Linux configuration the tool falls through to links `-ldl`. For OpenBSD it now
links the same libraries without it, checked by generating the build files.

</details>

- [OpenBSD arm64 resume stages ask before downloading, so a run with nothing staged shows no errors](https://github.com/wekan/node-patches/commit/d266ff2).
  Thanks to xet7.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/bc2ed87">OpenBSD arm64 builds in stages, each job resuming the last</a>. Thanks to xet7.</summary>

Its aarch64 VM is emulated on the x86-64 runner, and a Node build takes several
times the six hours a job may run, so it never finished. The build job now
builds until a deadline and saves the workspace with its timestamps; up to five
resume jobs continue it, skipping configure, and the one that finishes checks
and attaches the binary. The other OpenBSD builds run as before.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/790d983">OpenBSD builds get past V8's cpu.cc</a>. Thanks to xet7.</summary>

The ports hunk that gives OpenBSD an FPU in `cpu.cc` landed after a glibc
`#else` that Node 26 added, so every OpenBSD build stopped at "#elif after
#else" - the preprocessor rejects that even in the RISC-V code an x64 build
skips. The hunk now closes the outer `#if V8_OS_LINUX`.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/10a210e">NetBSD's openssl-cli links without -ldl</a>. Thanks to xet7.</summary>

The NetBSD OpenSSL patch mapped the library to FreeBSD's BSD-x86_64
configuration but not the `openssl-cli` tool, which fell through to Linux's and
linked `-ldl`; NetBSD has no libdl. The tool's three gyp files now map NetBSD as
FreeBSD, checked by generating the build files for NetBSD.

</details>

- [Release All Missing no longer stops at an old V8 URL in the NetBSD patch](https://github.com/wekan/node-patches/commit/ea35e7a).
  Thanks to xet7.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/2077efa">The OpenBSD and NetBSD x64 builds compile</a>. Thanks to xet7.</summary>

**NetBSD:** Node's bundled OpenSSL picks its per-platform headers by
compiler macros, and knew FreeBSD and OpenBSD but not NetBSD. A NetBSD
x86-64 build therefore got the 32-bit `linux-elf` configuration, and
`crypto/bn/asm/x86_64-gcc.c` failed to assemble. The new
`dist/netbsd/netbsd-openssl-config.patch` routes NetBSD to `BSD-x86_64` in
the 63 dispatcher headers and in the three gyp files, as FreeBSD is routed.

**OpenBSD:** 7.7's base clang 16.0.6 has no `std::atomic_ref`, which V8
uses. The build now runs on OpenBSD 7.8, whose base LLVM is 19.1.7, the
version Node 26 asks for.

`tests/workflow-logic.sh` fails for an OpenBSD release older than 7.8, or a
NetBSD OpenSSL patch that does not route x86-64 to `BSD-x86_64`.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/3e41efe">The OpenBSD arm64 build compiles OpenSSL</a>. Thanks to xet7.</summary>

Node's bundled OpenSSL has no BSD arm64 configuration: arm64 builds other
than Linux, OpenHarmony, macOS and Windows fell through to linux-x86_64
sources and linux-elf headers, and OpenBSD arm64 failed compiling
`crypto/bn/asm/x86_64-gcc.c`. It is now configured `--openssl-no-asm`, and
`dist/bsd-arm64` gives a BSD on arm64 the linux-aarch64 no-asm sources and
headers (the gyp list and 31 dispatcher headers). `tests/workflow-logic.sh`
checks the apply-map, the patch and the flag.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/e159065">Android binaries need only Android's libc</a>. Thanks to xet7.</summary>

The NDK's `clang++` linked `libc++_shared.so`, which Termux has only after
`pkg install libc++`, so every Android binary stopped in the smoke test with
"library libc++_shared.so not found". The C++ library is now linked
statically. `releases/pull-image.sh` also closes a `[` test it left open,
which printed "[: missing ']'" on every pull.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/365ea26">The OpenBSD x64 build links</a>. Thanks to xet7.</summary>

The OpenBSD ports patch carried `-Wl,-rpath,${EOPENSSL_LIB}`, for the ports
tree's build against an external OpenSSL. Here the variable is unset, the empty
`-rpath` took `--start-group` as its value, and every executable failed with
"stray --end-group". The line is left out.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/f703673">The NetBSD x64 build compiles c-ares</a>. Thanks to xet7.</summary>

Node's c-ares config for NetBSD names a `getservbyport_r` that NetBSD declares
only under `_NETBSD_SOURCE`, and whose return value c-ares would read the wrong
way round. `netbsd-cares-getservbyport` makes c-ares use `getservbyport`.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/a57d9ba">The Android x86 build links mksnapshot</a>. Thanks to xet7.</summary>

`build-android.sh` gave gyp `x86`, but gyp and V8 say `ia32`, so V8 compiled no
code generator. gyp now gets `ia32` (the NDK keeps `x86`), and android-x86
applies `dist/ia32` like i386 and win32.

</details>

Thanks to above GitHub users for their contributions and translators for their translations.

# v26.11.1 2026-10-13 node-patches release

**In short:** the **android-x86**, **android-armv7**, **android-arm64** and **android-x64** builds are fixed.

This release fixes the following bugs:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/3eda43c">Build V8's 32-bit x86 host tools with SSE2 for android-x86</a>. Thanks to xet7.</summary>

V8's build tools run on the build machine, and for a 32-bit target they are
32-bit host programs (`gcc -m32`). On x86 that targets i686 without SSE2, which
V8 refuses ("Did not detect required SSE2 support on ia32/x64"), so the
android-x86 job stopped while building them. `releases/build-android.sh` now
adds `-msse2 -mfpmath=sse` to the host compilers for android-x86 only; the
target is unchanged, as the Android x86 ABI already guarantees SSSE3.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/724139c">Build Node for Android without Temporal, as Termux does</a>. Thanks to xet7.</summary>

Node's Rust crates (Temporal, ICU4X) are one library for both halves of a cross
build: `deps/crates/crates.gyp` sets a Rust target only for Windows and macOS.
On Linux the build machine's x86_64 crates were linked into V8's 32-bit host
tools, and the android-armv7 job failed with "i386:x86-64 architecture of
input file libnode_crates.a is incompatible with i386 output"; android-arm64,
whose host tools are 64-bit, got as far as linking the Android binary and
failed there ("libnode_crates.a ... is incompatible with aarch64linux"); and
android-x64, the same CPU as the build machine, linked them and found glibc's
symbols missing from Android's libc ("undefined symbol: __errno_location",
`gnu_get_libc_version`, `posix_spawn*`). `releases/build-android.sh` now configures
with `--v8-disable-temporal-support`, as Termux's own Node package is built.
Every Android CPU builds, and `Temporal` is the only thing missing on Android.
WeKan does not use it. Building the crates for both halves is listed in TODO
Later.

</details>

Thanks to above GitHub users for their contributions and translators for their translations.

# v26.11.1 2026-10-13 node-patches release

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9e41405">Build Node.js for Android (Termux) on all four Android CPUs</a>. Thanks to xet7.</summary>

New platforms `android-arm64`, `android-armv7`, `android-x64` and `android-x86`:
the same Node.js release as every other platform, with OpenSSL, ICU, SQLite,
c-ares, zlib and libffi bundled, so the binary needs only Android's libc (API
24 and up) and can be carried inside a WeKan bundle for Termux. Termux's own
`nodejs` package was at 26.4.0 when 26.11.1 was current, and is linked to
Termux's shared libraries. `releases/build-android.sh` cross compiles with
Android NDK r30, the NDK Termux uses, pinned by checksum: the target with the
NDK's clang, V8's host tools with the runner's GCC, as 32-bit programs for the
32-bit targets. `dist/android` carries Termux's nodejs patches, adapted
(Termux paths, `localhost` on IPv6, `OS=="android"` in V8's and libuv's gyp,
bionic runtime fixes), and a zlib fix so the bundled zlib reads CPU features
with `getauxval`; `android-armv7` also takes `dist/arm`. Each binary runs
`tests/runtime-smoke.cjs` inside Termux's own Docker image before it is named
or attached, which also checks `process.platform` and Termux's `tmp`.
`tests/workflow-logic.sh` checks the apply-map, the patch checksums and docs,
the pinned NDK and the test-before-publish order. The hosted builds have not
run yet.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/455b802">Release All works with a GitHub CLI older than 2.48</a>. Thanks to xet7.</summary>

The release script read the list of earlier releases with
`gh api --paginate --slurp`, and `--slurp` exists only from GitHub CLI 2.48
on. With an older `gh` the release stopped with "unknown flag: --slurp".
`--paginate` alone prints the pages one after another, and `gh_pages()` now
reads them that way. A truncated page is still an error, never a shorter list.
`tests/remoteRelease.test.py` feeds it pages the way `gh` prints them.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6951ffe70be51dc8c6419bc866b9d43b939e3a0d">Pull the build container images with retries and Docker Hub mirrors</a>. Thanks to xet7.</summary>

All eight Linux container builds of one run died in their first seconds: six
timed out getting a Docker Hub token, and the two qemu builds hit Docker Hub's
unauthenticated pull limit, and `docker run` pulls only once.
`releases/pull-image.sh` now pulls each image first - from Docker Hub with a
retry, then from mirror.gcr.io, then for Debian from Amazon ECR Public's Docker
Official Images - and tags a mirror's copy with the name the build uses.
`tests/workflow-logic.sh` runs it against a fake docker for each case, with
negative tests, and checks the step comes before every container build. Hosted
builds were not run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/47a72f67883a8114b0c4aad880f66c57c186024d">Build Node.js v26.11.1: new source baseline, histogram patch now upstream</a>. Thanks to xet7.</summary>

Every v26.11.1 build stopped at the source audit, whose URL baseline was
recorded from v26.10.0: 26.11.1 adds 39 URLs, 29 of them in the TF-PSA-Crypto
part of Mbed TLS that LIEF now vendors, the rest issue, specification and paper
references in undici, npm, OpenSSL, V8, spdlog and two Node source files. All
are comments or message text, nothing fetches them, and no telemetry keyword is
new. The baseline is re-recorded from the v26.11.1 tag (17,640 files).

The i386 and win32 builds would then have failed: v26.11.1 keeps hdr-histogram's
AVX2 dispatch off 32-bit x86 itself, so dist/ia32's histogram patch no longer
applies and is removed. `tests/patches-apply.sh` still checks that guard - it
passes on v26.11.1 and fails on v26.10.0 - and every section applies to
v26.11.1. Hosted builds were not run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/f5e687a2e850df0931ff47a38336b6af3d11693b">Attach each platform's binary to the release as soon as its build is done</a>. Thanks to xet7.</summary>

The binaries used to reach the GitHub Release only in the final job, after all
sixteen builds had finished, so a platform built in twenty minutes waited hours
for the slowest one, and a cancelled run attached nothing at all. Now each build
job attaches its own `node-<platform>` binary, its `.sha256sum` and the Windows
`.lib` as its last step, through `releases/upload-release-assets.sh`
(`gh release upload --clobber`, binary before checksum, retried and
size-checked). That step uses `always()` gated on the naming step's own
outcome, so finished platforms are attached even when the run is cancelled.

A new `release` job resolves the tag once, hands it to every build and creates
the release. The final job no longer uploads binaries: it reads the release's
assets, reports missing platforms (a binary without its checksum counts as
missing), writes the notes, and runs with `always()` when the `release` job
succeeded. `release-all-missing.yml` gets the same behaviour through the
reusable workflow. There is no combined checksum file to rebuild.

`tests/releaseUpload.test.py` adds positive and negative tests for the workflow
shape, cancellation and the upload script; `tests/workflow-logic.sh` passes and
actionlint is clean. Hosted builds and publication were not run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/0c89733fcdbaaa70a38bcfa2197cf4ed955a998c">Distinguish known upstream references from new audit findings</a>. Thanks to xet7.</summary>

Initialize the upstream URL/hash comparison baseline from the official
Node v26.10.0 Git tag used by Actions (17,483 scanned files). No configured
suspicious keywords or denied hashes were found. New upstream URLs are now
checked instead of skipped because the baseline was missing.

Report counts of known baseline URL matches. Print documented reference
explanations only while the exact file hash matches. New URLs, suspicious
keywords and denied hashes still fail; no whole-domain or patch-directory
exemptions are added. Positive and negative audit tests pass. Full platform
builds and publication were not run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/4b255ccd737f6b485da360bb164bb8b000bc5758">Distinguish known dependency keyword false positives from new findings</a>. Thanks to xet7.</summary>

Report documented, exact dependency keyword matches as known false
positives for default outbound reporting. New or changed matches remain
unclassified warnings for review. Independent source and binary risk
checks remain active. Current dependency inventories have no matches
requiring new exemptions. Positive and negative launcher tests, risk
tests and offline audits pass across all six release repositories.
This changes release logs only; no application UI or hosted release
was exercised. Existing Upcoming regression coverage is retained.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/f4614b1085b1ee353d1b8f2f00fb9d6a80fabe2e">Fix Windows release source paths and allow scoped version links</a>. Thanks to xet7.</summary>

Pass a shell-relative checkout path to the Node release resolver so
Git Bash does not receive a native Windows path. This fixes the shared
win64 and win-arm64 source-selection failure before compilation.
Optional per-file URL patterns permit explicitly configured version
links while other new hosts, paths and query strings still fail.
Offline positive and negative release and indicator tests pass; native
Windows builds and hosted publication were not run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/1cdcbd944b6d25cc9841be19b54f81d60f896a28">Accept valid GitHub SSH origins in release launchers</a>. Thanks to xet7.</summary>

Release All and Release All Missing accept HTTPS and SSH clone URLs
with or without .git, including git@github.com:wekan/node-patches.
Incorrect repositories and lookalike hosts still stop the release.
Offline positive and negative launcher tests and source audits pass;
no hosted release was run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9fcea85">Add release menus and automated dependency checks</a>. Thanks to xet7.</summary>

Add build.sh and build.bat with Release All and Release All Missing menus.
New releases validate Upcoming notes, commit pending files, push and dispatch
the resolved upstream version. Missing builds keep the existing version and
use the existing platform planner.

Dependency checks use automated indicators instead of mandatory AI review.
Changed hashes or absent review records only warn. Known hashes, suspicious
keywords and new URLs with an established baseline stop builds. The initial
upstream URL inventory is optional; source and artifact indicator scans run
without requiring a full review of vendored code. Offline launcher, indicator
and workflow tests pass; hosted compilation/publication were not run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/f773252">Fix Node.js 26 ARMv6 and RISC-V builds</a>. Thanks to xet7.</summary>

The v26.9.0 runner builds exposed two remaining platform failures. ARMv6 now
sets an explicit architecture version so V8 does not combine ARMv7 instructions
with the selected VFPv2 FPU. RISC-V Maglev calls the public floating-point
min/max assembler methods, avoiding undefined template references when linking
`mksnapshot`. All sixteen platform patch sets apply to upstream v26.9.0, and
workflow logic tests pass. GitHub runners still need to compile and smoke-test
the two binaries.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/4a4d3f9">Fix Node.js 26 scalar and ARM compiler errors</a>. Thanks to xet7.</summary>

The v26.9.0 builds exposed additional compiler errors on i386, ARMv6,
ARMv7, ARMHF and RISC-V64. Use scalar string hashing and JSON stringification
where Highway's fixed-width vectors are unavailable, avoid an x64-only SSE2
intrinsic on i386, and remove an invalid constexpr qualifier from ARM CPU
feature detection. All sixteen platform patch sets apply to upstream v26.9.0;
workflow logic tests pass. GitHub runners still need to compile and smoke-test
the affected binaries.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/2e8e259">Validate Node.js 26 missing-release requests and build results</a>. Thanks to xet7.</summary>

The missing-platform workflow passes its requested version as an environment
value, checks that release overrides use the configured Node.js 26 major, and
reports a failed build as a failed workflow run. It continues to call the shared
release-all workflow, so missing platforms receive the current source patches.
Workflow logic and version-validation checks pass.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/08e6edf">Fix Node.js 26 builds on 32-bit, RISC-V, PPC64LE and Windows</a>. Thanks to xet7.</summary>

Node.js 26.9.0 exposed V8 typed-array assertions on 32-bit targets, a
16-lane SIMD instantiation on scalar RISC-V, and a PPC64LE TOC range error.
Apply checksum-verified source patches for these compiler failures. Windows
ARM64 now installs its Rust target before building; Win32 disables Rust-backed
Temporal because Rust has no Win32 target. All platform patch sets apply to
v26.9.0, and the workflow logic suite passes. GitHub workflow binary builds
remain to verify the compiler fixes on each platform.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/d336e76">Refresh
Node.js 26 workflow guidance</a>. Thanks to xet7.</summary>

Both release workflows use `node-major.txt` and the shared resolver to select
the newest 26.x tag, currently v26.9.0. Update workflow examples and macOS
toolchain guidance to match Node.js 26.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/3dd1187">Use
portable sed syntax in the release workflow</a>. Thanks to xet7.</summary>

Use a named backup with `sed -i` in the target build and release-notes steps,
then remove it. This works with BSD sed on macOS and GNU sed on Linux. The
workflow logic suite now passes on macOS.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/a481067">Build
the newest Node.js 26.x release</a>. Thanks to xet7.</summary>

Set the build line to Node.js 26.x, currently v26.9.0. Remove two V8 patches
whose fixes are already upstream, and rebase the 32-bit Windows patch onto
the new release. The platform patch sets all apply to v26.9.0; a full binary
build still needs a release workflow run.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/985eed7">Warn
when a platform's binary is missing from a completed release run</a>. Thanks
to xet7.</summary>

Run 93080552267: mac-x64 built successfully (correct arch, checksum computed)
but its `actions/upload-artifact@v7` `CreateArtifact` call failed with
`ENOTFOUND` - a transient runner DNS/network glitch, not a build failure.
"attach to the release" only checked whether ANY platform produced a binary,
so the run finished green and mac-x64 quietly never reached the release;
nothing said so. The step already computes which of the matrix's platforms
are present in `dist/` for the `Platforms:` line - this compares that same
list against the full expected set and emits a `::warning::` naming whatever
is missing, pointing at `release-all-missing.yml` (which already exists to
build exactly a gap like this) rather than requiring someone to notice by
comparing sixteen build jobs' logs by hand. Still `always()` and still not a
failure: a partially-successful run is the whole point of that job
condition. `tests/workflow-logic.sh` passes unchanged.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/875b4bb">Build
PowerPC target snapshots and reject Node runtime startup failures</a>.
Thanks to xet7.</summary>

The released PowerPC binary reports its version but aborts while initializing
V8. Build real target snapshot tools under QEMU, as for s390x, and require
JavaScript, separate V8 contexts, crypto and compression to execute before
accepting either platform's artifact. The gate reproduces the released failure
and passes with official same-version Node. Workflow positive and negative tests
pass; the complete corrected PowerPC source rebuild still needs a CI run.

</details>

**In short:** the first patch set, for the upstream Node.js **v24.x** line, and the
repository that carries it — a **patches-only** repo modelled on
[Betterbird/thunderbird-patches](https://github.com/Betterbird/thunderbird-patches).
It holds no Node.js source: patches are organised by platform into a common
**`all/`** section and the **`ia32/`**, **`arm/`**, **`mac/`** and **`win32/`**
family sections, and the **Release All** / **Release All Missing** workflows clone
the newest upstream release, verify and apply each platform's sections, and build
the sixteen-platform binary set that WeKan embeds. The patches restore **32-bit
Windows**, keep Node v24.20.0's **histogram AVX2** path off **32-bit x86**, add the
**32-bit x86** and **32-bit ARM** SIMD/build flags, and correct
**Apple Clang** and **V8** compile errors; **s390x** builds with a real
**mksnapshot** under **qemu-user** instead of the big-endian V8 simulator, so it
needs no patch of its own. The fourteenth platform is **armv6** — Raspberry Pi 1
and Zero, which nobody publishes a Node.js for any more, though V8 and
`configure.py` still carry the support and only the build was missing.
Below that: the fixes the **first run** turned up — a `mv` that could never
work and killed all thirteen builds seconds after cloning, release notes read from a
tree this repo does not have, and a `.lib` listed as a platform — the two **test
scripts** that now catch that class of failure in a second instead of hours, and the
design docs and maintainer instructions the repo is set up with.

This release adds the following patch sections for the upstream Node.js v24.x line:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/f882649">Select FreeBSD's native Clang compiler for Node builds</a>. Thanks to xet7.</summary>

The supplied Release All run built and uploaded fifteen targets; FreeBSD alone
failed before compilation. Node v24.20.0 defaults to `gcc` and `g++` there, but
FreeBSD supplies Clang as `cc` and `c++`. The missing executable reaches an
upstream compiler probe whose failure return has five values while its caller
expects four, producing `ValueError: too many values to unpack (expected 4)`.
The FreeBSD VM now exports `CC=cc CXX=c++` for both configure and gmake.

The regression test executes the workflow's actual VM command block, checks
compiler selection in configure and gmake, and compiles and runs C++20 code.
Removing the export fails the negative test. The complete offline workflow
suite and every platform's patch application against v24.20.0 pass. The exact
upstream compiler probe reproduces the supplied failure with a missing compiler
and succeeds with the selected names on the Linux test host. A complete native
FreeBSD Node rebuild still requires the FreeBSD VM runner; it was not run on
that Linux host.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/773e881">Build Node.js for Windows ARM64 and FreeBSD x64</a>. Thanks to xet7.</summary>

Release All now uses upstream's supported `vcbuild arm64` target on a Windows
x64 runner and performs a native FreeBSD x64 clang/gmake build inside a FreeBSD
14 VM. The VM action is commit-pinned, and both targets reuse the same verified
patch application, checksums, accumulating release and Release All Missing path
as the existing fourteen targets.

Offline coverage requires all three platform registries to contain the same
sixteen names, verifies the ARM64 vcbuild target and immutable FreeBSD action,
and keeps every workflow shell block under syntax coverage. AIX ppc64 and
SmartOS x64 still require native self-hosted runners that GitHub Actions does
not provide; Android and OpenHarmony are not standalone desktop/server release
executables.

</details>

**The common section** (`dist/all/`) - applied to every platform.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">v8-turboshaft-template-disambiguator — adds the template keyword a stricter compiler requires</a>. Thanks to xet7.</summary>

`deps/v8/src/compiler/turboshaft/int64-lowering-reducer.h` needs an explicit
`template` disambiguator on a dependent member call, which some compilers this repo
builds with reject without it. It is valid C++ everywhere, so it is applied to every
platform.

</details>

**32-bit x86** (`dist/ia32/`) - applied to i386 and win32.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">v8-gyp-ia32-push-registers — selects V8's ia32 stack-scanning source so 32-bit x86 links</a>. Thanks to xet7.</summary>

V8 12.8+ has no ia32 `push_registers_masm.asm`, only `push_registers_asm.cc`, so
`tools/v8_gypfiles/v8.gyp` selects the `.cc` variant for an ia32 host or target. Its
`_WIN32` branch is written in Clang syntax, which is why the win32 build uses ClangCL.
Split by hunk from the former combined v8-gyp patch; the s390x half is in the s390x
section.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">zlib-sse2 — gives the bundled zlib the -msse2 flag its SSE2 intrinsics need on 32-bit x86</a>. Thanks to xet7.</summary>

On x86_64 SSE2 is part of the architecture; on 32-bit x86 gcc targets plain i686 and
rejects the SSE2 intrinsics zlib's SIMD source uses. `deps/zlib/zlib.gyp` adds
`-msse2` (and the Xcode / MSVS equivalents) for `target_arch=="ia32"`. Node's ia32
build already requires an SSE2 CPU, so this only asks for what the binary needs
anyway. Split by hunk from the former combined zlib patch; the NEON half is in the
ARM section.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">icu-cross-build — maps ia32 to x86 for the ICU genccode host tool</a>. Thanks to xet7.</summary>

`tools/icu/icu-generic.gyp` maps the `ia32` dest-cpu to the `x86` name the ICU
`genccode` host tool expects, so the ICU data step runs during a 32-bit build instead
of failing on an unknown architecture.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/c6db32e">histogram-avx2-x64-only — keeps a 64-bit intrinsic out of the i386 build</a>. Thanks to xet7.</summary>

Node.js v24.20.0 enabled hdr-histogram's runtime AVX2 implementation on both
x86_64 and i386. That implementation extracts two 64-bit lanes with
`_mm_extract_epi64`; GCC accepted the source under `-m32`, but the intrinsic
left unresolved references when the i386 build linked `node_mksnapshot`.

The patch keeps runtime AVX2 dispatch on x86_64 and uses hdr-histogram's
existing scalar fallback on ia32. The patch-application test checks both sides
of that boundary after applying the complete i386 patch set: x64 remains in the
guard and i386 does not.

</details>

**32-bit ARM** (`dist/arm/`) - applied to armhf and armv7.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">zlib-neon — gives the bundled zlib the -mfpu=neon flag, and keeps the ARMv8 CRC path off ARMv7</a>. Thanks to xet7.</summary>

On arm64 NEON is the baseline; on 32-bit ARM it is an extension and the SIMD file is
otherwise compiled as plain ARMv7-A, so its NEON intrinsics fail to inline.
`deps/zlib/zlib.gyp` adds `-mfpu=neon` for `target_arch=="arm"`, scopes the ARMv8-only
`zlib_arm_crc32` dependency to arm64, and sets `ARMV8_OS_*` directly so 32-bit ARM
links. Split by hunk from the former combined zlib patch.

</details>

**Apple Clang** (`dist/mac/`) - applied to mac-x64 and mac-arm64.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">crypto-kmac-aggregate-init — uses the brace initialiser Apple Clang accepts for KMAC</a>. Thanks to xet7.</summary>

`src/crypto/crypto_kmac.cc` uses C++20 parenthesized aggregate initialisation that GCC
and modern Clang accept but the macOS runner's Apple Clang rejects. The patch uses the
portable brace form instead, the same style `crypto_hash.cc` already uses.

</details>

**Windows 32-bit** (`dist/win32/`) - applied to win32.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/9aa6398">32bit-windows-build — restores the 32-bit Windows (x86 / ia32) build upstream removed in Node 23</a>. Thanks to xet7.</summary>

Upstream stopped building 32-bit Windows in Node 23
([nodejs/node#53184](https://github.com/nodejs/node/pull/53184)). WeKan still ships a
`node-win32.exe`, so the patch puts back the `valid_arch` and arch matchup in
`configure.py`, the ia32-scoped `/SAFESEH:NO` and `TargetMachine` settings in
`common.gypi`, the `win-x86` `libUrl` special-case in `src/node_metadata.cc`,
`/arch:SSE2` in `toolchain.gypi`, the `x86` argument and `amd64_x86` cross toolchain
in `vcbuild.bat`, and the Windows x86 row in `BUILDING.md`. The generic 32-bit x86
pieces a win32 build also needs are in the ia32 section.

</details>

and adds a fourteenth platform:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/c5d6ca4">armv6 — Raspberry Pi 1 and Zero, which nobody else publishes a Node.js for</a>. Thanks to xet7.</summary>

nodejs.org dropped its ARMv6 binaries after Node 11 and unofficial-builds has
none, so an ARMv6 board has no Node.js runtime at all — the same gap this
repository already fills for loong64 and 32-bit Windows, and the same shape: the
SUPPORT is still in the source, only the build was missing.

V8 still lists it. `deps/v8/src/codegen/arm/assembler-arm.cc` has
`static const unsigned kArmv6 = 0u;` with `kArmv7 = kArmv6 | (1u << ARMv7)`, and
accepts `--arm-arch=armv6`, printing *"Supported values are: armv8 /
armv7+sudiv / armv7 / armv6"* for anything else. `configure.py` still carries
`is_arch_armv6()` setting `arm_version='6'`, and `vfp` — VFPv2, the ARMv6 FPU —
is still in `valid_arm_fpu`. ARMv5 is the one that really is gone: V8's list
stops at armv6, which is why armel stays in the "deliberately not here" list.

It is built like armhf — cross compiled from an i386 container, because
`v8config.h` refuses a 32-bit ARM target on a 64-bit host — with
`--with-arm-fpu=vfp` and `-march=armv6+fp`, the Raspberry Pi OS baseline for
those boards.

**The `-march` has to ride on `CC` and `CXX`, not on `CFLAGS`,** and that is why
`matrix.extra_cflags` exists at all: `configure.py` decides `arm_version` by
PROBING the compiler's predefined macros — `is_arch_armv6()` looks for
`__ARM_ARCH_6*__` — so a `-march` that is only in `CFLAGS` is invisible to it
and the build would come out ARMv7 while claiming to be ARMv6. The field is
empty for every other platform, which leaves their `CC` exactly as it was.

It takes the COMMON patch set only, unlike armhf and armv7. `dist/arm` is the
NEON patch — it puts `-mfpu=neon` on zlib's SIMD targets — and ARMv6 has no
NEON, so that flag would be a compile error rather than a speed-up. Nothing is
lost: `zlib.gyp` gates every ARM SIMD path on `arm_fpu == "neon"`, so an armv6
build selects the scalar code by itself and the patch has nothing to fix.

**What is and is not verified.** The workflow parses, both test suites pass
(`tests/workflow-logic.sh` caught the release-notes platform list, which is why
it is updated in both places), the apply-map returns the common set for armv6
and the NEON set for armhf/armv7, and every claim about V8 and `configure.py`
above is quoted from the v24.x source. The BUILD itself is not verified here and
cannot be: it is a multi-hour ARM cross compile, so the first run is its test —
and armhf, the same shape, has been measured past 180 minutes at ~85%, so 360 is
the timeout.

</details>

and fixes what the armv6 runs turned up:

**armv6** - the two walls the first two runs hit, each in something that is not
armv6 code at all.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/c6eaea4">armv6 passes -marm, or glibc's own headers refuse the hard-float ABI</a>. Thanks to xet7.</summary>

The first armv6 build died 82 seconds in, on the first four files it compiled:

```
/usr/arm-linux-gnueabihf/include/bits/stdio.h:40:1: sorry, unimplemented:
Thumb-1 'hard-float' VFP ABI
make[1]: *** [deps/openssl/openssl.target.mk:1308: .../ssl/d1_msg.o] Error 1
```

Debian's `arm-linux-gnueabihf` gcc defaults to **Thumb**. On ARMv7 that is
Thumb-2, which supports the hard-float VFP ABI — which is why armhf and armv7
have never needed to say anything about it. `-march=armv6` has only **Thumb-1**,
and GCC has never implemented the hard-float VFP ABI for Thumb-1, so the
toolchain's default mode and this `-march` are a combination the compiler
refuses.

What made it read like a broken toolchain rather than a missing flag is WHERE it
refuses: inside glibc's own headers, on every static inline in `stdio.h`,
`stdlib.h` and `byteswap.h`. Not one file of ours appears in the error.

`-marm` builds in ARM mode instead — which is what Raspberry Pi OS builds these
boards with anyway — and is the only change: `-march=armv6+fp -mfpu=vfp
-mfloat-abi=hard` stay exactly as they were, and so does the `arm_version='6'`
`configure.py` probes out of them.

`tests/workflow-logic.sh` grows the check that any target naming `-march=armv6`
also passes `-marm`, verified BOTH ways: it passes as committed, and removing
`-marm` from the matrix makes it fail with the reason. A one-word flag in a
build that only fails after apt, a clone and a minute of compiling is the kind
that goes missing twice.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/d5a9fe5">armv6 gets the HWY_BROKEN_EMU128 define armv7 already had, or V8's JSON stringifier will not compile</a>. Thanks to xet7.</summary>

With `-marm` in, the second run got 45 minutes further and stopped in V8:

```
deps/v8/third_party/highway/src/hwy/ops/shared-inl.h:368:27: error:
static assertion failed: Too many lanes
  note: the comparison reduces to '(16 <= 1)'
deps/v8/src/json/json-stringifier.cc:3356:33: error: no matching function for
call to 'Set(hwy::N_SCALAR::FixedTag<unsigned char, 16>&, int)'
```

Highway's `HWY_BROKEN_EMU128` defaults to **1** for GCC older than 14 — a GCC
bug Highway works around by target rather than by version — and when it is 1
Highway drops its fallback target from **EMU128**, sixteen emulated lanes, to
**SCALAR**, one. `json-stringifier.cc` asks for `hw::FixedTag<uint8_t, 16>` on
that path unconditionally, and one lane cannot hold sixteen.

Upstream already carries the workaround — for s390x, for AIX, and for 32-bit ARM
— but the ARM condition is an exact `arm_version==7`. An ARMv6 build sets
`arm_version` to 6, from the compiler's own `__ARM_ARCH_6*__`, so it never
matched: ARMv6 was the one 32-bit ARM target left on SCALAR.
`dist/all/v8-gyp-armv6-hwy-emu128.patch` makes the condition read
`arm_version==7 or arm_version==6`.

**The 6-versus-7 distinction was never about the bug**, which belongs to the
compiler: the object that failed is a HOST object, built by the same container's
`g++` that compiles the armhf and armv7 jobs successfully WITH the define. And
EMU128 is Highway's pure C++ emulation of 128-bit vectors, so enabling it asks
nothing of the CPU — it is the same code ARMv7 has been compiling all along.

It is in the COMMON section rather than `dist/arm`, for two reasons: the change
sits inside a `v8_target_arch=="arm"` condition, so it is a no-op everywhere
else, and armv6 does not take `dist/arm` at all — that is the NEON patch.

Verified against real upstream: `tests/patches-apply.sh` fetches Node v24.19.0
and applies every section, this patch included, for all fourteen platforms; the
patched `v8.gyp` still parses; and the trio check sees its `.patch`,
`.sha256sum` and `.md`. The BUILD is the next CI run, as before.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/3d16f16">armv6 builds for the CPU those boards have, so V8's 8-byte atomics are lock-free</a>. Thanks to xet7.</summary>

With `-marm` and the `HWY_BROKEN_EMU128` define in, the third run got **74
minutes** further — past the host tools and into the real ARM cross compile —
and stopped in V8:

```
deps/v8/src/common/segmented-table.h:124:44: error: static assertion failed
static_assert(std::atomic<FreelistHead>::is_always_lock_free);
  required from 'class SegmentedTable<JSDispatchEntry, 268435456>'
```

`FreelistHead` is two `uint32`s, so that is an **8-byte atomic**. The plain
ARMv6 baseline has `LDREX`/`STREX` for words only; the 64-bit pair,
`LDREXD`/`STREXD`, arrived in **ARMv6K**. Without them an 8-byte atomic is not
lock-free, the assertion is false, and V8's JS dispatch table — leaptiering,
which is on by default — does not compile.

The fix is `-mcpu=arm1176jzf-s` instead of `-march=armv6+fp`, and it is not a
workaround: **that is the CPU these boards have.** The Raspberry Pi 1 and the
Zero are ARM1176JZF-S, which is ARMv6KZ — ARMv6K plus the security extensions —
so building for the baseline was asking for a machine narrower than anything
that will ever run this bundle, and paying for it with V8.

Nothing else moves. `-marm`, `-mfpu=vfp` and `-mfloat-abi=hard` stay;
`configure.py` still probes `__ARM_ARCH_6*__` and still comes out at
`arm_version` 6, so `--arm-arch=armv6` and the `HWY_BROKEN_EMU128` patch —
which keys on `arm_version==6` — apply exactly as before.

The guard covers both walls now, and reads the armv6 matrix entry rather than
grepping for a flag string that has just changed: ARM mode, an ARMv6K CPU, and
hard-float. Checked in the failing direction too — putting `-march=armv6+fp`
back fails it with *"asks for a CPU without LDREXD"*.

</details>

and fixes the following in the release workflows:

**Release All** - the workflow that clones upstream, applies the patches and
publishes.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6f673ce1536f17cdd1d90e5e7366a54137919173">The upstream tree is moved into the workspace once, not twice, so the builds get past the clone</a>. Thanks to xet7.</summary>

The first run failed all thirteen builds, three seconds after cloning, before a
compiler ever started - and the publish job with them, since it then had no
artifact to attach. The step moves the cloned Node.js tree up beside
`_patches/`:

```
shopt -s dotglob
mv nodesrc/* .
mv nodesrc/.git .
```

`dotglob` is what makes `nodesrc/*` include the dotfiles, so the glob had
ALREADY moved `.git`. The second `mv` could only ever answer `cannot stat
'nodesrc/.git': No such file or directory`, and under `set -e` that ended the
step. The line is gone; `rmdir nodesrc` is now the assertion that the move was
complete, since it refuses a non-empty directory, and a check that `.git` really
arrived says so in one line rather than leaving `git apply` to fail obscurely.

Verified end to end here, not only read: a real shallow clone of `v24.19.0`,
moved, checksum-verified and patched, for `x64` (one section) and for `win32`
(five patches across three sections), after which the patched tree's own
`./configure` completes.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6f673ce1536f17cdd1d90e5e7366a54137919173">The release notes carry upstream's own notes again, fetched from the tag rather than read from a tree that is not there</a>. Thanks to xet7.</summary>

The publish job composed the notes by reading
`doc/changelogs/CHANGELOG_V24.md` out of the workspace. That job checks out THIS
repository - which carries patches, not a Node.js tree - so the file was never
there and the notes could only ever come out as the header with nothing under
it. It now fetches that changelog from `nodejs/node` at the tag that was built.
A tag is immutable, so the file it reads is the changelog of exactly the source
the binaries were built from, and a 404 leaves the header alone instead of
pasting an error page into the release.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6f673ce1536f17cdd1d90e5e7366a54137919173">The Windows import library stops appearing on the release as a platform of its own</a>. Thanks to xet7.</summary>

The Windows jobs upload `node-win32.lib` beside `node-win32.exe` - the import
library native addons link against. The notes step turned every downloaded
artifact into a platform name and dropped only the `.sha256sum` files, so the
`.lib` became a platform called `win32.lib`, listed beside the real ones. It is
filtered out with the checksums now.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6f673ce1536f17cdd1d90e5e7366a54137919173">The actions are off the deprecated Node 20 runtime</a>. Thanks to xet7.</summary>

Every job warned that `actions/checkout@v4` and `actions/download-artifact@v4`
target Node.js 20 and were being forced onto Node 24. They move to the majors
WeKan's own release workflow already runs - `checkout@v7`,
`upload-artifact@v7`, `download-artifact@v8` - which target Node 24 themselves.

</details>

and fixes the three builds the second run lost:

**Windows** - both builds, dead in their first seconds, on the first thing the
build does.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6e2cc9e">The Windows builds get past their first step: patches are checked out byte-exact</a>. Thanks to xet7.</summary>

win64 and win32 both died seconds after cloning:

```
sha256sum: 'v8-turboshaft-template-disambiguator.patch'$'\r': No such file
sha256sum: WARNING: 1 listed file could not be read
```

and the step ended with exit code 1.

Git for Windows checks text files out with CRLF — `core.autocrlf=true` is its
default and `actions/checkout` does not turn it off — so the `.sha256sum` files
arrived with a trailing carriage return and `sha256sum -c`, which reads the
FILENAME out of that file, went looking for a file whose name ends in one. The
`.patch` files had been converted too, so had the checksum somehow passed,
`git apply` would have failed next on a patch whose every line ends CRLF while
the upstream file it patches ends LF.

`.gitattributes` now marks `*.patch` and `*.sha256sum` as `-text`: no checkout
converts them, on any platform, which also matters because a patch's own content
may legitimately be CRLF — `win32/32bit-windows-build` patches `vcbuild.bat`.
The build's check no longer hands the file to `sha256sum -c` either; it compares
the recorded hash itself, with any CR stripped. That is the belt to the braces,
since `.gitattributes` only helps a checkout that happens after it.

</details>

**IBM Z** - the one big-endian platform, now built like a native s390x build.

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/36232d9f2c2ad8537a7d0c1b2b44aff647866c86">The s390x build script parses again - an apostrophe was ending it early</a>. Thanks to xet7.</summary>

The build that replaced the simulator died three seconds in, before it compiled
anything: `line 41: unexpected EOF while looking for matching "`, and the
release job correctly reported that no platform produced a binary. One character
caused it. The cross-compile body is a single-quoted `sh -c '...'` argument, and
the line that verifies the gyp edit read `grep -q "want_separate_host_toolset':
0"` - that apostrophe ENDS the single-quoted argument, and a single quote cannot
be escaped from inside one, not with a backslash and not by nesting it in double
quotes. Everything after it was parsed as something else and the script never
reached `make`.

`config.gypi` holds `'want_separate_host_toolset': 0`, so the check reads the
same line with the quote matched by a dot - `grep -qE
"want_separate_host_toolset.: *0"` - and the block stays one argument.
`tests/workflow-logic.sh` gains a check that extracts every `run:` block from
both workflows, substitutes the `${{ }}` expressions the way Actions does before
a shell sees them, and hands each to `bash -n`. Every check before it reads what
the blocks DO, which is why none noticed a block that cannot be parsed at all.
It fails on the previous line, naming the step, and passes on this one.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/7778e1e">s390x builds a real mksnapshot under qemu-user instead of V8's big-endian simulator</a>. Thanks to xet7.</summary>

Every cross target runs mksnapshot as a host binary that SIMULATES the target
inside V8. The little-endian ones (ppc64le, riscv64, loong64) simulate fine, but
the big-endian s390x simulator segfaulted every time it generated the
snapshot - `Segmentation fault (core dumped)`, `v8_snapshot` Error 139 - and
single-threaded mode, dropping the register-allocator stress flag, and a 16 MB
simulated stack all failed to stop it.

s390x now builds the way nodejs.org does: a REAL s390x mksnapshot, no
simulator. The new `cross-qemu` build mode turns `want_separate_host_toolset`
off so the V8 build-tools compile for the target, registers qemu-user via
binfmt, and runs those s390x tools through it with `QEMU_LD_PREFIX` pointing at
the cross toolchain's libraries. The object files are still cross-compiled at
native speed; only the few seconds a build-tool runs are emulated. Because it is
a clean native-style build, the two `dist/s390x` simulator patches are removed -
s390x needs no patch of its own now.

Unproven until a run confirms it, so s390x stays BEST-EFFORT in the matrix
(`continue-on-error`, the only platform that is): nodejs.org publishes
linux-s390x for every release and WeKan's `resolve-node-source.sh` takes its
Node.js from nodejs.org first, so the gap costs a WeKan bundle nothing
meanwhile, and the platform comes back by itself the day it builds.

</details>

and adds the following tests:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6f673ce1536f17cdd1d90e5e7366a54137919173">Two test scripts that run without a 13-platform build</a>. Thanks to xet7.</summary>

A build takes hours on thirteen platforms and cannot run in the sandbox at all,
so the failures worth catching are the ones that kill a job in its first
seconds - which is precisely what the `mv` above was.

`tests/workflow-logic.sh` needs no network and no runner. It EXTRACTS the shell
blocks out of `release-all.yml` and RUNS them against a fabricated workspace,
rather than restating them in a test, so a pass means the workflow's own lines
behave. Its negative test puts the removed `mv nodesrc/.git .` back and requires
the block to fail, which is what proves it can tell the two apart. It also
checks that the build matrix, `release-all-missing.yml`'s platform list and the
release notes' list name the same platforms, that the apply-map answers for
every platform, that each patch is a complete `.patch`/`.sha256sum`/`.md` trio
whose checksum matches, and that no build applies two sections touching one
file.

`tests/patches-apply.sh` answers the question the repository lives or dies on:
does every platform's patch set still apply to the upstream release the build
would clone. It reconstructs a tree of exactly the files the patches touch -
derived from their own headers, so a patch that starts touching another file is
fetched without anyone remembering - and applies each platform's sections
cumulatively, checksum first, as the workflow does. No clone: a gigabyte to
answer a question about thirteen files. It exits 77 when upstream is
unreachable, so a sandbox without network says so instead of reporting a green
run it did not do.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/6e2cc9e">Guards so the second run's two failures cannot come back unnoticed</a>. Thanks to xet7.</summary>

`tests/workflow-logic.sh` now also checks that `.gitattributes` marks `*.patch`
and `*.sha256sum` as `-text`, since a repository without that line is one
Windows checkout away from the failure above; that the build's checksum check —
extracted from the workflow and run, as everything else in that file is —
accepts a `.sha256sum` written with CRLF and still rejects a wrong hash; and
that s390x is the ONLY platform marked best-effort, because a platform that
quietly stops building is a platform nobody notices is gone.

</details>

and documents how to work on this repository:

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/0b9679b">AGENTS.md — what a contributor, human or otherwise, has to know before touching a patch</a>. Thanks to xet7.</summary>

A patches-only repository is unusual enough that the obvious first move is the
wrong one: there is no Node.js source here to edit, so a change is a change to a
`.patch` file, and it has to apply to a tag nobody has cloned yet. `AGENTS.md`
writes that down — the directory layout and which platform reads which section,
that patches are applied to the newest upstream RELEASE tag rather than a branch
head, how to verify one applies before pushing, and which workflow builds what.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/44a2ce0">Every place that counts the platforms says fourteen, and the historical ones say when they meant thirteen</a>. Thanks to xet7.</summary>

Adding armv6 above made a number wrong in eleven places — `AGENTS.md`,
`CLAUDE.md`, both design docs, both test scripts and both workflows still said
thirteen platforms, and two of them said it as `13`. A build-matrix count in
prose is exactly the kind of fact that rots quietly: nothing fails, and the next
reader trusts it.

The distinction that mattered while fixing them is that **not every "thirteen"
was wrong**. The first run's failure really did kill thirteen builds three
seconds after cloning — that is a fact about that run, not about the matrix — so
those sentences keep the number and now say so out loud (*"thirteen of them at
the time, fourteen since armv6"*) instead of leaving the next reader to guess
whether it is history or a stale count.

One count was wrong for a different reason: `tests/patches-apply.sh` and both
instruction files describe the no-clone trick as *"a gigabyte to answer a
question about thirteen files"*. The patches touch **twelve** files. Counted
from the patch headers themselves, which is where the script gets them too.

</details>

<details>
<summary><a href="https://github.com/wekan/node-patches/commit/8999131">The maintainer rules move to WeKan's CLAUDE.md and AGENTS.md, and the copies here are removed</a>. Thanks to xet7.</summary>

`CLAUDE.md` and `AGENTS.md` here said who maintains this repository, who commits
and as whom, and how the CHANGELOG is written. Every word of that is true of each
repository WeKan clones into its `.tools/` directory and none of it is specific
to this one, so it was a second copy of a rule — and a second copy drifts. WeKan's
own `CLAUDE.md` and `AGENTS.md` now carry the rules for all of them, including
the layout of `.tools/` and the instruction not to add these files back here.

What was genuinely about THIS repository was already elsewhere and stays:
`docs/Design/Directory-structure.md` and `docs/Design/How-the-build-works.md` for
the layout and the build, `dist/README.md` for the sections and the apply-map,
and each test script's own header for what it checks. The design doc and the
README point at WeKan's files for the rules, so a reader who starts here still
finds them.

</details>

Thanks to above GitHub users for their contributions.
