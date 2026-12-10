# How the build works

This repo carries no Node.js source. The build reconstructs the source at run time:
**clone upstream → verify → apply patches → build → publish**. Two workflows do it.

## Release All (`.github/workflows/release-all.yml`)

A `workflow_dispatch` (also callable as a reusable workflow) that builds one upstream
Node.js version for all sixteen platforms and uploads the binaries to that version's
GitHub Release.

1. **Pick the version.** The `version` input, or — when empty — the newest upstream
   `v<MAJOR>.x` release, where `MAJOR` is read from `node-major.txt`
   (`releases/newest-release.sh`). "Release" means a published tag, never a branch
   head or a commit between releases.
2. **Check out the patches** into `_patches/` (`actions/checkout`), keeping the repo's
   own files (the patch sections) separate from the Node.js tree about to be created.
3. **Clone upstream at the tag** — shallow, single branch — and move it into `$PWD`:
   ```sh
   git clone --depth 1 --single-branch --branch "$V" \
     https://github.com/nodejs/node.git nodesrc
   COMMIT="$(git -C nodesrc rev-parse HEAD)"   # the exact bytes built from
   mv nodesrc/* nodesrc/.git .   # $PWD is now an ordinary Node.js source tree
   ```
   `--branch "$V"` is the one release tag the patch set is for (the newest `v<MAJOR>.x`
   release), `--single-branch` fetches that ref and no other head, and `--depth 1`
   takes only the tag's commit with no history behind it — so the clone is the newest
   24.x release and nothing else. `$COMMIT` is recorded in the run summary and the
   release notes (see below), so every binary traces to the upstream source it was
   built from. From here every build step works in `$PWD` exactly as it would on a
   source fork — which is why the compile flags did not have to change when the source
   fork became a patch set.
4. **Verify and apply this platform's sections.** The apply-map
   (`releases/dist-dirs-for.sh`) names the `dist/` sections the target gets — `all`
   first, then its families — and each section's patches are checksum-verified and
   applied in filename order:
   ```sh
   for d in $(dist-dirs-for.sh "$PLATFORM"); do        # e.g. win32 -> all ia32 win32
     for p in _patches/dist/$d/*.patch; do
       ( cd _patches/dist/$d && sha256sum -c "$(basename "${p%.patch}").sha256sum" )
       git apply "$p"
     done
   done
   ```
   The checksum is verified **before** the patch is applied — a corrupted or
   hand-edited patch fails the build loudly instead of being applied wrong. A patch
   that does not apply cleanly to the pristine upstream tag also fails here, which is
   the signal to re-port it. No single build applies two sections that touch the same
   file, so order within a build never conflicts.
5. **Build** the platform natively or with its configured cross toolchain.
   PPC64LE and s390x use `cross-qemu`: the cross compiler builds target objects,
   and `want_separate_host_toolset=0` makes V8 build real target snapshot tools.
   QEMU executes those tools through binfmt with `QEMU_LD_PREFIX` pointing at the
   target libraries. Remaining cross targets use host snapshot tools; Windows
   builds use ClangCL.
6. **Validate cross-qemu runtimes.** PPC64LE and s390x must execute
   `tests/runtime-smoke.cjs` with their newly built Node before artifact naming
   or upload. It checks target architecture, JavaScript, a second V8 context,
   JSON, crypto and zlib. Any failure stops that platform's build. `--version`
   alone is insufficient: it can succeed before V8 initializes, as the released
   PPC64LE v24.20.0 did before aborting on ordinary JavaScript. The same smoke
   reproduces that failure while the official same-version binary passes under
   the same QEMU/runtime libraries. The changed PPC64LE source build still needs
   a complete rebuild; workflow tests do not certify the resulting binary.
7. **Checksum and publish.** Each platform writes `node-<platform>.sha256sum` beside
   its binary, and the build job's LAST step attaches both (plus the Windows
   `.lib`) with `releases/upload-release-assets.sh` (`gh release upload --clobber`,
   binary before checksum, retried and size-checked) — the moment that platform is
   built and checked, without waiting for the other builds, and also when the run
   is cancelled after it. A first `release` job resolves the tag once and creates
   the release; the final `publish` job only reads the release's assets, reports
   missing platforms and writes the notes. A release
   **accumulates**: a rebuilt platform overwrites only its own two assets; every other
   platform's binary is left in place, so all sixteen collect on one release across
   however many runs it takes. The release notes carry a **provenance table** — the
   upstream repo, the `v<MAJOR>.x` branch, the tag, and the exact commit — resolved
   from the tag with `git ls-remote` (immutable, so it matches what the build jobs
   cloned).

Windows ARM64 uses upstream's supported `vcbuild arm64` cross-build on the
Windows x64 runner. FreeBSD x64 builds natively with clang and gmake in a
FreeBSD 14 VM; the VM action is pinned to an immutable commit and copies the
result back into the shared checksum/publish path.

OpenBSD (`openbsd-x64`, `openbsd-arm64`) and NetBSD (`netbsd-x64`, `netbsd-arm64`) build the
same way, natively in a VM of each with commit-pinned actions. Node.js releases
neither, so the patch sets their own packagers keep are carried, adapted to
Node 26:

- **OpenBSD:** OpenBSD ports' `lang/node` patches, in `dist/openbsd`. The build
  uses base Clang, and the workspace is mounted `wxallowed`, because V8's
  `mksnapshot` runs the code it generates.
- **NetBSD:** pkgsrc's `lang/nodejs` patches, which are already at 26.11.1, in
  `dist/netbsd`. The build uses GCC 14 from pkgsrc with libstdc++ linked in,
  sets `GYP_DEFINES=OS=netbsd`, and runs `paxctl +m` on `mksnapshot`,
  `node_mksnapshot` and `node`. ARM64 also uses the BSD ARM64 OpenSSL patch
  and resumes from checkpoints between VM jobs. The i386, ARMv6 and ARMv7
  builds use checksum-verified NetBSD 10.1 32-bit userland sets and pkgsrc
  GCC 14 inside a matching 64-bit guest. A null mount reuses the source tree.

Each binary then runs `tests/runtime-smoke.cjs` inside its own VM, which checks
that it reports that BSD and CPU. Node 24 also supports AIX
ppc64 and SmartOS x64, but GitHub-hosted Actions supplies neither OS nor its
native SDK/toolchain. Those require dedicated self-hosted runners and are not
claimed as buildable workflow targets. OpenHarmony is an application platform
build, not part of the standalone executable set published here.

Android is built for Termux, on all four Android CPUs (`android-arm64`,
`android-armv7`, `android-x64`, `android-x86`). Termux packages Node.js itself,
but behind upstream and linked to Termux's shared OpenSSL, ICU, SQLite, c-ares,
zlib and libffi, so its binary cannot be carried inside anything else. These
bundle every dependency and need only Android's libc (bionic), API level 24 and
up. `releases/build-android.sh` cross compiles with the Android NDK (r30, the
NDK Termux uses, checksum-pinned) on the x64 runner: the target with the NDK's
clang, V8's host tools with the runner's GCC, as 32-bit host programs for the
32-bit targets. `dist/android` carries Termux's nodejs patches, adapted, plus a
zlib fix for the bundled zlib. Before a binary is named or attached it runs
`tests/runtime-smoke.cjs` inside Termux's own Docker image (x86_64 and i686
natively, aarch64 and arm under qemu-user), which also checks it reports
`process.platform === 'android'` and Termux's temporary directory.

## Release All Missing (`.github/workflows/release-all-missing.yml`)

Building all sixteen to obtain one that failed is wasteful — several platforms take
hours. This workflow builds only what a release lacks:

1. **Plan.** List the release's assets and compare against the sixteen platforms. A
   platform counts as present only when BOTH `node-<platform>[.exe]` and
   `node-<platform>.sha256sum` are on the release, so a half-published platform is
   rebuilt rather than left broken.
2. **Build the missing set** by calling `release-all.yml` (a reusable workflow) with a
   `platforms` filter of exactly those. The build steps are not duplicated — a second
   copy of sixteen platforms' flags would drift.

It uses a **distinct concurrency group** from `release-all.yml`: a reusable workflow
that requests a group already held by its caller deadlocks. Mutual exclusion where it
matters still holds, because the actual build+upload happens inside `release-all.yml`,
which keeps its own group.

## Why build platforms nodejs.org already ships

Two reasons, spelled out in the workflow header:

- **The fixes.** The patch set carries build-configuration fixes (ICU, `/SAFESEH`,
  zlib flags) that any platform benefits from, and a bundle set should not be half
  built on patched Node.js and half on stock Node.js depending on the CPU.
- **The backstop.** A fallback only works if it covers everything. When nodejs.org or
  unofficial-builds has not published a version for a platform yet, this repo is what
  fills the gap — and it can only fill a gap it builds.

## Keeping up with upstream releases

Nothing to do for a new **patch** release of the same major: the build already
targets the newest `v<MAJOR>.x` release, so when upstream ships v24.20.0 the next run
clones and builds it against the existing sections — no version to type, no directory
to add. Only if a patch no longer applies to the newer release does the build fail, at
the `git apply` step, which is the signal to re-port that one patch.

To re-port a patch: clone upstream at the failing tag, apply the section, fix the
patch, regenerate it (`git diff` / `git format-patch`), recompute its `.sha256sum`,
update its `.md`, and add a CHANGELOG entry.

## Moving to a new major line

1. Edit `node-major.txt` (e.g. `24` → `26`).
2. Clone upstream at the new line's newest release and verify every section still
   applies; re-port what does not.
3. Recompute the changed `.sha256sum`s, update the `.md`s, add a CHANGELOG entry, and
   run **Release All** (no `version` → the newest release of the new major).

See [Patch-format.md](Patch-format.md) for the three-file convention.
