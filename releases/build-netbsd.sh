#!/bin/sh
# Use the native 64-bit guest for x64/arm64 and a matching 32-bit NetBSD
# userland for i386/ARM. A null mount reuses the patched build tree.
set -eu

platform="$1"
shift
case "$platform" in
  netbsd-x64|netbsd-arm64) exec sh _patches/releases/build-openbsd.sh "$platform" "$@" ;;
  netbsd-i386) sets_arch=i386; packages_arch=i386 ;;
  netbsd-armv7) sets_arch=evbarm-earmv7hf; packages_arch=earmv7hf ;;
  netbsd-armv6) sets_arch=evbarm-earmv6hf; packages_arch=earmv6hf ;;
  *) echo "Unsupported NetBSD platform: $platform" >&2; exit 2 ;;
esac

# Keep the userland outside the source directory so checkpoint archives contain
# only the patched source and build output.
workspace="$PWD"
scratch_root="$(dirname "$workspace")/.tools/tmp"
mkdir -p "$scratch_root"
scratch="$(mktemp -d "$scratch_root/netbsd32.XXXXXX")"
guest="$scratch/root"
mounted=false
cleanup() {
  if $mounted; then
    # Compiler descendants may still be releasing /work after the deadline.
    # Never remove the guest while the source tree is mounted inside it.
    retries=30
    until umount "$guest/work"; do
      if [ "$retries" -eq 0 ]; then
        echo "NetBSD workspace still mounted at $guest/work" >&2
        return 1
      fi
      retries=$((retries - 1))
      sleep 2
    done
  fi
  rm -rf "$scratch"
}
trap 'status=$?; cleanup || exit 1; exit "$status"' EXIT
mkdir -p "$guest"
base_url="https://archive.netbsd.org/pub/NetBSD-archive/NetBSD-10.1/$sets_arch/binary/sets"
curl -fsSL --retry 3 "$base_url/SHA512" -o "$scratch/SHA512"
for set in base comp etc; do
  archive="$set.tgz"
  curl -fsSL --retry 3 "$base_url/$archive" -o "$scratch/$archive"
  expected="$(awk -v file="($archive)" '$2 == file { print $4 }' "$scratch/SHA512")"
  actual="$(cksum -a SHA512 "$scratch/$archive" | awk '{ print $NF }')"
  [ -n "$expected" ] && [ "$actual" = "$expected" ] || {
    echo "NetBSD 10.1 $sets_arch $archive checksum mismatch" >&2; exit 1;
  }
  tar -xzf "$scratch/$archive" -C "$guest"
  rm -f "$scratch/$archive"
done
cp /etc/resolv.conf "$guest/etc/resolv.conf"
chroot "$guest" /bin/sh -eu -c 'cd /dev && sh MAKEDEV std random'
# The extracted userland never boots, so certctl_init has not populated
# OpenSSL's hashed trust store for pkg_add.
chroot "$guest" /usr/sbin/certctl rehash
chroot "$guest" /usr/bin/env "PKG_PATH=https://cdn.NetBSD.org/pub/pkgsrc/packages/NetBSD/$packages_arch/10.1/All" \
  /usr/sbin/pkg_add gcc14 python313 gmake bash openssl libatomic
mkdir -p "$guest/work" "$guest/opt/openssl-static"
for lib in ssl crypto; do
  test -s "$guest/usr/pkg/lib/lib$lib.a"
  ln -s "/usr/pkg/lib/lib$lib.a" "$guest/opt/openssl-static/lib$lib.a"
done
/sbin/mount_null "$workspace" "$guest/work"
mounted=true
chroot "$guest" /usr/bin/env \
  PATH=/usr/pkg/bin:/usr/pkg/sbin:/bin:/sbin:/usr/bin:/usr/sbin \
  STAGE_DEADLINE="${STAGE_DEADLINE:-}" NETBSD32_PORT="$packages_arch" \
  /bin/sh -c 'cd /work && exec sh _patches/releases/build-openbsd.sh "$@"' sh "$platform" "$@" \
  --shared-openssl --shared-openssl-includes=/usr/pkg/include \
  --shared-openssl-libpath=/opt/openssl-static --shared-openssl-libname=ssl,crypto
