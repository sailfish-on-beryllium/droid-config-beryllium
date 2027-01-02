#!/bin/bash
# Build the Sailfish OS image for beryllium with the steps of README.md
# ("Building", sections 3 to 6), nothing more. README.md stays the reference;
# this script only saves typing them.
#
# Run from $ANDROID_ROOT, in the SDK each step names:
#
#   hybris/droid-configs/tools/build-image.sh patches    # HABUILD SDK, once after the sync
#   hybris/droid-configs/tools/build-image.sh android    # HABUILD SDK
#   hybris/droid-configs/tools/build-image.sh packages   # Platform SDK, then checks the result
#
# Run `android` before every `packages`, also when nothing changed on the
# Android side: copy-hal.sh moves the fingerprint library out of out/, and the
# incremental make puts it back (README.md, section 4).
#
# Environment as in README.md; defaults:
#   VENDOR=xiaomi DEVICE=beryllium PORT_ARCH=aarch64 RELEASE=5.2.0.23
set -euo pipefail

: "${VENDOR:=xiaomi}" "${DEVICE:=beryllium}" "${PORT_ARCH:=aarch64}" "${RELEASE:=5.2.0.23}"
export VENDOR DEVICE PORT_ARCH RELEASE
TARGET=$VENDOR-$DEVICE-$PORT_ARCH
BP=rpm/dhd/helpers/build_packages.sh
TOOLS=$(dirname "$0")

die() { echo "build-image: $*" >&2; exit 1; }
run() { echo "+ $*"; "$@"; }
in_target() { run sb2 -t "$TARGET" -m sdk-install -R zypper -n "$@"; }

[ -f build/envsetup.sh ] && [ -d rpm/dhd ] || die "run from \$ANDROID_ROOT"

case "${1:-}" in
patches)
    run hybris-patches/apply-patches.sh --mb
    ;;
android)
    set +u  # envsetup.sh and breakfast use unset variables
    source build/envsetup.sh
    breakfast "$DEVICE"
    set -u
    run make -j"$(nproc)" hybris-hal droidmedia libbiometry_fp_api libhidlshim_beryllium
    ;;
packages)
    started=$(date +%s)
    # 4. Packages
    run hybris/mw/sailfish-fpd-community/rpm/copy-hal.sh
    run $BP --droid-hal
    run $BP --configs
    in_target --plus-repo "$PWD/droid-local-repo/$DEVICE" in --allow-unsigned-rpm droid-config-$DEVICE
    # The device repository of this release is published from this build.
    run sb2 -t "$TARGET" -m sdk-install -R ssu dr adaptation-community
    echo all | run $BP --mw
    run $BP --gg
    run $BP --build=hybris/mw/sailfish-fpd-community --spec=rpm/droid-biometry-fp.spec
    run $BP --build=hybris/mw/sailfish-fpd-community --spec=rpm/sailfish-fpd-community.spec
    run $BP --version
    # 5. LVM boot and recovery images
    run rpm/dhd/helpers/build_bootimg_packages.sh
    in_target in cryptsetup openssh-server openssh-clients
    in_target --no-gpg-checks in \
        droid-local-repo/$DEVICE/droid-hal-$DEVICE-kernel-[0-9]*.rpm \
        droid-local-repo/$DEVICE/droid-hal-$DEVICE-kernel-modules-[0-9]*.rpm
    run $BP --build=hybris/droid-hal-img-boot
    # 6. Image; --mic returns 0 even when mic stops, so check the result.
    # The image takes the local packages only: --mic adds the local
    # repository, so leave the published one out of the kickstart meanwhile.
    ks=hybris/droid-configs/installroot/usr/share/kickstarts/Jolla-@RELEASE@-$DEVICE-@ARCH@.ks
    cp "$ks" "$ks.published"
    trap 'mv -f "$ks.published" "$ks"' EXIT
    run sed -i "/^repo --name=adaptation-community-$DEVICE-@RELEASE@ /d" "$ks"
    # The SDK target adds two build-host post snippets (90_*); the second
    # edits /etc/zypp/zypper.conf, which the image lacks (beryllium-ci README).
    for b in 90_accept_unsigned_packages 90_zypper_skip_check_access_deleted; do
        run sed -i "/^### begin $b$/,/^### end $b$/d" "$ks"
    done
    run $BP --mic
    run "$TOOLS/check-image.sh" --since "$started"
    ;;
*)
    sed -n '2,17s/^# \{0,1\}//p' "$0"
    exit 2
    ;;
esac
