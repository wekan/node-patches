#!/bin/sh
# Build Node.js natively inside the FreeBSD, OpenBSD or NetBSD VM, from
# the patched upstream tree in the current directory.
#
#   sh _patches/releases/build-openbsd.sh <platform> [configure flags...]
#
# Run by release-all.yml's build job and by its resume jobs
# (openbsd-resume.yml), so both build exactly the same way.
#
# STAGED BUILDS. openbsd-arm64 runs an aarch64 VM on an x86-64 runner, so the
# whole machine is emulated, and a Node build takes far longer than the six
# hours a GitHub job may run: the first attempts stopped compiling OpenSSL, and
# then ICU, at the limit. With STAGE_DEADLINE (seconds since the epoch, the VM's
# clock synced) set, gmake is stopped before the deadline instead - GNU make
# passes SIGTERM to the compilers it started and deletes the targets they had
# not finished - and .stage-partial marks the tree for the next job, which
# restores the workspace with its timestamps and runs this again: configure is
# skipped because out/Makefile is there, and make builds only what is missing.
# Without STAGE_DEADLINE the build runs to the end, as for every other platform.
set -eu

platform="$1"
shift

case "$platform" in
  netbsd-*)
    # NetBSD 10's base compiler predates Node 26's C++20 requirements.
    export CC=/usr/pkg/gcc14/bin/gcc CXX=/usr/pkg/gcc14/bin/g++
    export LDFLAGS="-static-libstdc++ -static-libgcc"
    export GYP_DEFINES=OS=netbsd
    # V8 requires lock-free 64-bit atomics in its dispatch tables. Target
    # CMPXCHG8B on x86 and LDREXD/STREXD on the Raspberry Pi ARM1176 CPU.
    case "${NETBSD32_PORT:-}" in
      i386) export CFLAGS="-march=i686" CXXFLAGS="-march=i686 -mstackrealign" ;;
      earmv6hf) export CFLAGS="-mcpu=arm1176jzf-s -marm -mfpu=vfp" CXXFLAGS="-mcpu=arm1176jzf-s -marm -mfpu=vfp" ;;
      earmv7hf) export CFLAGS="-march=armv7-a -mfpu=neon" CXXFLAGS="-march=armv7-a -mfpu=neon" ;;
    esac
    case "${NETBSD32_PORT:-}" in
      i386|earmv6hf|earmv7hf) export CFLAGS_host="$CFLAGS" CXXFLAGS_host="$CXXFLAGS" ;;
    esac
    ;;
  freebsd-*)
    export CC=cc CXX=c++
    # FreeBSD single-file injection requires a position-independent executable.
    export CFLAGS=-fPIE CXXFLAGS=-fPIE LDFLAGS=-pie
    ;;
  openbsd-*)
    # V8 runs generated code from mksnapshot and needs a wxallowed filesystem.
    fs="$(df -P . | awk 'NR==2 {print $6}')"
    mount -u -o wxallowed "$fs" || true
    ulimit -d "$(ulimit -H -d)" || true
    export CC=cc CXX=c++
    ;;
  *) echo "Unsupported BSD target: $platform" >&2; exit 2 ;;
esac

rm -f .stage-partial
if [ -f out/Makefile ]; then
  echo "Resuming a staged build: out/ is here, configure is skipped."
else
  ./configure "$@"
  case "$platform" in
    netbsd-*)
      # PaX MPROTECT also applies to the host snapshot tools.
      for mk in out/tools/v8_gypfiles/mksnapshot.target.mk out/node_mksnapshot.target.mk; do
        [ -f "$mk" ] || continue
        awk '{ print } /call do_cmd,link\)/ { print "\t/usr/sbin/paxctl +m $@" }' "$mk" > "$mk.pax"
        mv "$mk.pax" "$mk"
      done
      ;;
  esac
fi

# GCC can emit 64-bit atomic calls on 32-bit targets. Place the static
# runtime after the objects and GYP libraries so the linker can resolve them
# without introducing a pkgsrc dependency. This also covers node_js2c.
if [ -n "${NETBSD32_PORT:-}" ]; then
  NETBSD_ATOMIC_ARCHIVE="$("$CC" -print-file-name=libatomic.a)"
  [ -f "$NETBSD_ATOMIC_ARCHIVE" ] || NETBSD_ATOMIC_ARCHIVE=/usr/pkg/lib/libatomic.a
  [ -f "$NETBSD_ATOMIC_ARCHIVE" ] || { echo "Missing the static libatomic archive." >&2; exit 1; }
  export NETBSD_ATOMIC_ARCHIVE
  awk '/^cmd_link(_host)? =/ && !index($0, "$(NETBSD_ATOMIC_ARCHIVE)") {
           $0 = $0 " \"$(NETBSD_ATOMIC_ARCHIVE)\""
       }
       { print }' out/Makefile > out/Makefile.atomic
  mv out/Makefile.atomic out/Makefile
fi

# Keep gyp's action stamps between make runs. An action with several outputs
# (the libffi headers, the inspector protocol sources, torque) is written as a
# <hash>.intermediate stamp the outputs depend on, declared .INTERMEDIATE, so
# make deletes the stamp when it exits - and the stamp also depends on the
# phony FORCE_DO_CMD, so the next make, finding it gone, counts every input as
# newer and runs the action again. One build never notices; a staged build
# ran all three actions at the start of every stage, and their new headers
# made it compile the same 78 objects again each time - v26.12.1's
# openbsd-arm64 used twelve five-hour stages and still did not link.
# Naming those stamps .SECONDARY keeps them, so a stage resumes where the last
# one stopped; a changed input still regenerates.
#
# Only those stamps. A bare `.SECONDARY:` makes EVERY target secondary, and
# with Node's makefiles GNU make then works out the graph without running a
# single command: v26.13.0's openbsd-x64 printed nothing after
# "gmake -C out" for its whole 340 minutes (v26.12.1's built in 78), and
# every openbsd-arm64 stage compiled nothing. `gmake -n` on that Makefile
# answers in a second without the line and not in ten minutes with it. A
# stage saved with the bare line has it removed here.
grep -vx -e '\.SECONDARY:' -e '# releases/build-openbsd.sh: keep action stamps between staged builds.' \
  out/Makefile > out/Makefile.stage-tmp || true
mv out/Makefile.stage-tmp out/Makefile
stamps="$( (find out -name '*.mk' -exec grep -h '^\.INTERMEDIATE:' {} + || true) | sed 's/^\.INTERMEDIATE://' | tr '\n' ' ')"
if [ -n "$stamps" ] && ! grep -q '^\.SECONDARY: .*\.intermediate' out/Makefile; then
  printf '\n# releases/build-openbsd.sh: keep action stamps between staged builds.\n.SECONDARY:%s\n' "$stamps" >> out/Makefile
fi

case "$platform" in
  freebsd-*) jobs="$(sysctl -n hw.ncpu)" ;;
  *) jobs="$(sysctl -n hw.ncpuonline)" ;;
esac
if [ -n "${STAGE_DEADLINE:-}" ] && [ -n "${NETBSD32_PORT:-}" ]; then
  # The chroot must release its null mount before the stage can be saved.
  python3.13 _patches/releases/netbsd32-stage.py gmake -j"$jobs"
  if [ -f .stage-partial ]; then exit 0; fi
elif [ -n "${STAGE_DEADLINE:-}" ]; then
  echo "Building until $(date -r "$STAGE_DEADLINE") at the latest; the rest goes to the next job."
  gmake -j"$jobs" &
  make_pid=$!
  while kill -0 "$make_pid" 2>/dev/null; do
    if [ "$(date +%s)" -ge "$STAGE_DEADLINE" ]; then
      echo "This job's time for the build is up: stopping gmake to continue in the next job."
      touch .stage-partial
      kill -TERM "$make_pid" 2>/dev/null || true
      # gmake forwards the signal to the compilers and deletes their targets;
      # give it that time, then make sure nothing is left writing to out/.
      i=0
      while kill -0 "$make_pid" 2>/dev/null && [ "$i" -lt 120 ]; do sleep 1; i=$((i+1)); done
      pkill -KILL -x gmake 2>/dev/null || true
      pkill -KILL -x c++ 2>/dev/null || true
      pkill -KILL -x cc 2>/dev/null || true
      case "$platform" in
        netbsd-*) pkill -KILL -x cc1plus 2>/dev/null || true; pkill -KILL -x cc1 2>/dev/null || true ;;
      esac
      wait "$make_pid" 2>/dev/null || true
      exit 0
    fi
    sleep 30
  done
  # The build finished before the deadline: its own status decides.
  wait "$make_pid"
else
  gmake -j"$jobs"
fi

strip out/Release/node
case "$platform" in
  freebsd-*)
    if ! LC_ALL=C readelf -h out/Release/node | grep -q 'Type:[[:space:]]*DYN '; then
      echo 'out/Release/node is not a PIE.' >&2; exit 1
    fi
    exec sh _patches/tests/runtime-smoke.sh ./out/Release/node "$platform"
    ;;
  netbsd-*)
    /usr/sbin/paxctl +m out/Release/node
    if [ -n "${NETBSD32_PORT:-}" ]; then
      ldd out/Release/node > out/Release/node.ldd
      if grep -Eq '/usr/pkg/|not found' out/Release/node.ldd; then
        cat out/Release/node.ldd >&2
        echo 'The Node.js binary must run without pkgsrc libraries installed.' >&2
        exit 1
      fi
    fi
    ;;
esac
./out/Release/node _patches/tests/runtime-smoke.cjs "$platform"
