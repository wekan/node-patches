#!/usr/bin/env bash
# Execute the actual FreeBSD workflow block. The build commands stand in for
# the hours-long Node build; configure and gmake verify the exported toolchain,
# and the latter compiles and runs a real C++20 executable with it.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/out/Release" "$work/_patches/tests" "$work/_patches/releases"
cp "$ROOT/releases/build-openbsd.sh" "$work/_patches/releases/"
python3 - "$ROOT/.github/workflows/release-all.yml" "$work/build.sh" <<'PY'
import re, sys, yaml
workflow = yaml.safe_load(open(sys.argv[1]))
steps = workflow['jobs']['build']['steps']
step = next(s for s in steps if s.get('name') == 'Build natively in FreeBSD')
script = step['with']['run']
assert '${{ matrix.configure_flags }}' in script
open(sys.argv[2], 'w').write(script.replace('${{ matrix.configure_flags }}', '--openssl-no-asm')
    .replace('${{ matrix.platform }}', 'freebsd-arm64'))
PY
cat > "$work/configure" <<'SH'
#!/bin/sh
set -eu
[ "$CC" = cc ] && [ "$CXX" = c++ ] || exit 42
[ "$*" = --openssl-no-asm ]
command -v "$CC"
command -v "$CXX"
"$CC" -E -P -x c /dev/null > /dev/null
: > out/Makefile
SH
cat > "$work/bin/gmake" <<'SH'
#!/bin/sh
set -eu
[ "$CC" = cc ] && [ "$CXX" = c++ ] || exit 43
[ "$*" = '-j2' ]
# FreeBSD's cc links a non-PIE unless told otherwise; -no-pie first stands in
# for that default, and the workflow's CXXFLAGS/LDFLAGS come after it.
if [ "$(uname -s)" = Darwin ]; then
  # The host compiler produces Mach-O here. Check the requested ELF link flags
  # independently while still compiling and executing the C++ fixture.
  printf '%s\n' "${CFLAGS:-}|${CXXFLAGS:-}|${LDFLAGS:-}" > out/Release/link-flags
  set --
else
  # shellcheck disable=SC2086
  set -- -no-pie ${CXXFLAGS:-} ${LDFLAGS:-}
fi
"$CXX" "$@" -std=c++20 -x c++ -o out/Release/node - <<'CPP'
#include <array>
struct Buffer { const void* data; unsigned long len; };
int main() {
  std::array<int, 2> values{1, 2};
  Buffer b{.data = values.data(), .len = values.size()};
  return b.len == 2 && b.data != nullptr ? 0 : 1;
}
CPP
SH
cat > "$work/bin/sysctl" <<'SH'
#!/bin/sh
[ "$*" = '-n hw.ncpu' ] || exit 1
printf '2\n'
SH
cat > "$work/_patches/tests/runtime-smoke.sh" <<'SH'
#!/bin/sh
set -eu
[ "$2" = freebsd-arm64 ]
"$1"
SH
if [ "$(uname -s)" = Darwin ]; then
  cat > "$work/bin/readelf" <<'SH'
#!/bin/sh
set -eu
[ "$1" = -h ] && [ -x "$2" ]
case "$(cat out/Release/link-flags)" in
  '-fPIE|-fPIE|-pie') printf 'Type: DYN (expected ELF link flags)\n' ;;
  '||') printf 'Type: EXEC (default ELF link flags)\n' ;;
  *) exit 1 ;;
esac
SH
  chmod +x "$work/bin/readelf"
fi
chmod +x "$work/configure" "$work/bin/gmake" "$work/bin/sysctl"
(
 cd "$work"
 export PATH="$work/bin:$PATH"
 export CC=missing-freebsd-gcc CXX=missing-freebsd-g++
 sh build.sh
 ./out/Release/node
 # A regression to inherited/default gcc/g++ must fail, not merely produce
 # a successful compile using the host's coincidentally installed compiler.
 rm -f out/Makefile
 sed '/export CC=cc CXX=c++/d' _patches/releases/build-openbsd.sh > broken.sh
 if sh broken.sh freebsd-arm64 --openssl-no-asm > negative.log 2>&1; then
   echo 'FAIL: removing native compiler selection was not detected' >&2
   exit 1
 fi
 # The single-file injection needs a PIE here (WeKan v12.51 freebsd-x64):
 # building without the PIE flags must be caught by the workflow's own check.
 LC_ALL=C readelf -h out/Release/node | grep -q 'Type:[[:space:]]*DYN '
 sed '/export CFLAGS=-fPIE CXXFLAGS=-fPIE LDFLAGS=-pie/d' _patches/releases/build-openbsd.sh > nopie.sh
 grep -q "Type:\[\[:space:\]\]\*DYN " nopie.sh
 if sh nopie.sh freebsd-arm64 --openssl-no-asm > nopie.log 2>&1; then
   echo 'FAIL: a non-PIE FreeBSD node was not detected' >&2
   exit 1
 fi
 grep -q 'is not a PIE' nopie.log
 # Stop a build once it has written a checkpoint. Only the test process
 # receives the deadline signal; the production VM cleanup is stubbed here.
 rm out/Makefile out/Release/node
 mv bin/gmake bin/gmake-finish
 cat > bin/gmake <<'SH'
#!/bin/sh
set -eu
printf '%s\n' partial > out/freebsd-checkpoint
exec /bin/sleep 120
SH
 cat > bin/date <<'SH'
#!/bin/sh
if [ "$1" = +%s ]; then
 for i in 1 2 3 4 5; do
  [ -f out/freebsd-checkpoint ] && break
  /bin/sleep 1
 done
 test -f out/freebsd-checkpoint || exit 1
 echo 2
else
 echo 'test deadline'
fi
SH
 printf '%s\n' '#!/bin/sh' 'exit 0' > bin/pkill
 chmod +x bin/gmake bin/date bin/pkill
 STAGE_DEADLINE=1 sh build.sh
 test -f .stage-partial
 test -f out/Makefile
 test ! -e out/Release/node

 # Resume the same output tree. Removing configure turns any accidental
 # reconfiguration into a failure, even if make would eventually finish.
 mv bin/gmake-finish bin/gmake
 rm configure
 sh build.sh
 test "$(cat out/freebsd-checkpoint)" = partial
 test ! -e .stage-partial
 ./out/Release/node
)
echo 'freebsd-build: workflow exports native C/C++ toolchain; C++20 compile/run and negative regression pass.'
