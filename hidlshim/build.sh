#!/bin/bash
# Build libhidlshim_beryllium.so (qcrild setToExternal shim, see README.md)
# into the droid-config sparse tree. Links against generated stub libraries
# (libc.so, libdl.so, liblog.so with bionic's version nodes), so no device
# binaries are needed. Toolchain: the pinned clang used for the kernel.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
CLANG=${CLANG:-$HOME/hadk/toolchains/clang-r536225/bin/clang}
SRC=$ROOT/hidlshim/hidlshim.c
OUT=${OUT:-$ROOT/sparse/usr/libexec/droid-hybris/system/lib64/libhidlshim_beryllium.so}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
CF=(--target=aarch64-linux-android29 -O2 -fPIC -ffreestanding -nostdlib -shared -fuse-ld=lld)
stub() { # name version-node symbols...
    local n=$1 v=$2; shift 2
    { for s in "$@"; do echo "void $s(void) {}"; done; } > "$T/$n.c"
    echo "$v { global: $(printf '%s; ' "$@") local: *; };" > "$T/$n.map"
    "$CLANG" "${CF[@]}" -Wl,-soname,$n.so -Wl,--version-script,"$T/$n.map" -o "$T/$n.so" "$T/$n.c"
}
stub libc LIBC strlen
stub libdl LIBC dlsym
stub liblog LIBLOG __android_log_print
mkdir -p "$(dirname "$OUT")"
"$CLANG" "${CF[@]}" -fvisibility=hidden -Wl,-soname,libhidlshim_beryllium.so \
    -Wl,-z,defs -Wl,--hash-style=both -o "$OUT" "$SRC" "$T/libc.so" "$T/libdl.so" "$T/liblog.so"
sha256sum "$OUT"
