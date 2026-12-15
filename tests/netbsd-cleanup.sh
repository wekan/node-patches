#!/bin/sh
# Exercise the build script's EXIT trap without mounting a real workspace.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-.}/netbsd-cleanup.XXXXXX")
trap 'rm -rf "$work"' EXIT
sed -n '/^cleanup() {/,/^trap .* EXIT$/p' "$root/releases/build-netbsd.sh" > "$work/cleanup.sh"
cat > "$work/run.sh" <<'SH'
set -eu
scratch=$1/guest
guest=$scratch/root
mounted=true
mkdir -p "$guest/work"
touch "$guest/work/source"
attempts=0
umount() {
  test "$1" = "$guest/work" && test -f "$guest/work/source" || exit 99
  attempts=$((attempts + 1))
  echo "$attempts" > "$scratch/../attempts"
  [ "$attempts" -gt "$busy" ]
}
sleep() { test "$1" = 2; }
. "$1/cleanup.sh"
exit "$result"
SH
for case in '0 0 0 1' '2 0 0 3' '1 7 7 2' '99 0 1 31'; do
  set -- $case
  status=0
  busy=$1 result=$2 sh "$work/run.sh" "$work" || status=$?
  test "$status" = "$3"
  test "$(cat "$work/attempts")" = "$4"
  if [ "$3" = 1 ]; then
    test -f "$work/guest/root/work/source"
  else
    test ! -e "$work/guest"
  fi
done
echo 'NetBSD workspace cleanup, retry limit and build status passed.'
