#!/bin/bash
# Check the image that `build_packages.sh --mic` left in
# SailfishOScommunity-release-$RELEASE-$DEVICE/: a build can end with exit
# status 0 and still carry a wrong package. Exits non-zero on any failure.
#
#   hybris/droid-configs/tools/check-image.sh [--since <unix time>]
#
# Run from $ANDROID_ROOT, in the Platform SDK or on the host (needs rpm and
# unzip). --since: every locally built package in the image must be built
# after this time (build-image.sh passes the start of its `packages` step),
# and so must the image, so that nothing stale from an earlier run or another
# release slips in.
set -euo pipefail

: "${DEVICE:=beryllium}" "${PORT_ARCH:=aarch64}" "${RELEASE:=5.1.0.11}"
since=
[ "${1:-}" = --since ] && since=${2:?--since needs a time}

dir=SailfishOScommunity-release-$RELEASE-$DEVICE
repo=droid-local-repo/$DEVICE
fail=0
ok()  { echo "ok:   $*"; }
bad() { echo "FAIL: $*"; fail=1; }

zip=$(ls -t "$dir"/Sailfish_OS-"$RELEASE"-"$DEVICE"-*.zip 2>/dev/null | head -n1) ||
    true
[ -n "$zip" ] || { echo "FAIL: no image zip in $dir"; exit 1; }
if [ -n "$since" ] && [ "$(stat -c %Y "$zip")" -lt "$since" ]; then
    echo "FAIL: $zip is older than this build: mic made no image (see its output)"
    exit 1
fi
ok "image $zip"
ks=$(ls "$dir"/*.ks) packages=$(ls "$dir"/*.packages) urls=$(ls "$dir"/*.urls)

# The zip holds what flashing needs, for this release.
for f in hybris-boot.img hybris-recovery.img sailfish.img001 md5.lst; do
    unzip -l "$zip" | grep -q "/$f\$" && ok "zip has $f" || bad "zip lacks $f"
done
v=$(unzip -p "$zip" '*/os-release' | sed -n 's/^VERSION_ID=//p')
[ "$v" = "$RELEASE" ] && ok "os-release VERSION_ID $v" || bad "os-release VERSION_ID '$v', expected $RELEASE"

# Every release repository in the kickstart is this release.
other=$(grep '^repo ' "$ks" | grep -o 'releases/[0-9.]*/\|jolla-apps/[0-9.]*/\|features/[0-9.]*/' |
    grep -v "/$RELEASE/" || true)
[ -z "$other" ] && ok "kickstart repositories are $RELEASE" || bad "kickstart has other releases: $other"

# The adaptation packages are in the image.
for n in droid-hal-$DEVICE droid-config-$DEVICE droid-hal-version-$DEVICE \
         droid-hal-$DEVICE-img-boot droid-biometry-fp sailfish-fpd-community; do
    grep -q "^$n\.[a-z0-9_]* " "$packages" && ok "image has $n" || bad "image lacks $n"
done

# Locally built packages: present in the local repository, and new.
rpm_of() { # name -> path of the local rpm the image took for it
    local u
    for u in $(sed -n 's|^file:.*/||p' "$urls"); do
        [ "$(rpm -qp --qf '%{NAME}' "$repo/$u" 2>/dev/null)" = "$1" ] && { echo "$repo/$u"; return; }
    done
}
n=0
for u in $(sed -n 's|^file:.*/||p' "$urls"); do
    n=$((n + 1))
    [ -f "$repo/$u" ] || { bad "local package $u not in $repo"; continue; }
    if [ -n "$since" ]; then
        t=$(rpm -qp --qf '%{BUILDTIME}' "$repo/$u" 2>/dev/null)
        [ "$t" -ge "$since" ] || bad "local package $u is older than this build"
    fi
done
ok "$n locally built packages checked"

# Files the device needs from the local packages.
need() { # package file
    local p
    p=$(rpm_of "$1")
    [ -n "$p" ] || { bad "no local $1 in the image"; return; }
    rpm -qlp "$p" 2>/dev/null | grep -qx "$2" && ok "$1 has $2" || bad "$1 lacks $2"
}
lib=lib; [ "$PORT_ARCH" = aarch64 ] && lib=lib64
need droid-biometry-fp      /usr/libexec/droid-hybris/system/$lib/libbiometry_fp_api.so
need droid-hal-$DEVICE      /usr/libexec/droid-hybris/system/lib64/libhidlshim_beryllium.so
need droid-config-$DEVICE   /usr/libexec/droid-hybris/system/etc/init/qcrild_beryllium.rc
need droid-config-$DEVICE   /usr/share/ssu/repos.d/20-beryllium.ini
need droid-config-$DEVICE   /usr/share/ssu/features.d/adaptation-community-beryllium.ini

[ $fail -eq 0 ] && echo "check-image: all checks passed" || echo "check-image: FAILED"
exit $fail
