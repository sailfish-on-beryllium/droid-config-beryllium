# droid-config-beryllium

Sailfish OS configuration for the Xiaomi Poco F1 (beryllium): sparse files,
patterns and kickstart. Base: hybris-17.1
(LineageOS 17.1, Android 10) with a LineageOS 22.2 based 4.9 kernel.
Sailfish OS 5.1.0.11 and 5.2.0.23.

> These instructions are being validated. The first complete build that
> follows only this text is still to come; until then, expect rough edges.

## Repositories

| Path in the tree | Repository |
|---|---|
| device/xiaomi/beryllium | sailfish-on-beryllium/android_device_xiaomi_beryllium, branch hybris-17.1 |
| kernel/xiaomi/sdm845 | sailfish-on-beryllium/android_kernel_xiaomi_sdm845, branch hybris-17.1 |
| hybris/hybris-boot | sailfish-on-beryllium/hybris-boot, branch beryllium (until merged upstream) |
| hybris/mer-kernel-check | sailfish-on-beryllium/mer-kernel-check, branch beryllium (until merged upstream) |
| rpm | sailfish-on-beryllium/droid-hal-beryllium |
| hybris/droid-configs | sailfish-on-beryllium/droid-config-beryllium (this repository) |
| hybris/droid-hal-version-beryllium | sailfish-on-beryllium/droid-hal-version-beryllium |
| hybris/droid-hal-img-boot | sailfish-on-beryllium/droid-hal-img-boot-beryllium |

All of them, and the pinned third-party projects, come in through the local
manifest `beryllium.xml` in
[sailfish-on-beryllium/local_manifests](https://github.com/sailfish-on-beryllium/local_manifests)
(branch hybris-17.1), until it is merged into mer-hybris/local_manifests.

## Building

Follow the [HADK](https://docs.sailfishos.org/Develop/HADK/) for hybris-17.1,
with the values and extra steps below. Variables as in the HADK:

    VENDOR=xiaomi DEVICE=beryllium PORT_ARCH=aarch64 RELEASE=5.2.0.23
    ANDROID_ROOT=$HOME/hadk

### 1. SDKs

Set up the Platform SDK, the HABUILD SDK, and the tooling and target for
`SailfishOS-5.2.0.23` / `xiaomi-beryllium-aarch64` as the HADK describes.
Two device-independent notes:

- If `zypper ref` in the Platform SDK fails on the `adaptation0` repository,
  disable it first: `sudo zypper mr -d adaptation0`.
- The droid-hal build runs Android 10's `fs_config_generator.py`, which is
  Python 2. Install it in the target:

      sb2 -t xiaomi-beryllium-aarch64 -m sdk-install -R zypper in python

### 2. Sources (HABUILD SDK)

    cd $ANDROID_ROOT
    repo init -u https://github.com/mer-hybris/android.git -b hybris-17.1
    mkdir -p .repo/local_manifests
    curl -o .repo/local_manifests/beryllium.xml \
      https://raw.githubusercontent.com/sailfish-on-beryllium/local_manifests/hybris-17.1/beryllium.xml
    repo sync --fetch-submodules -c -j4

The tree is about 84 GB.

Kernel toolchain: the kernel builds with Android clang r536225 (clang 19),
which the hybris-17.1 prebuilts do not carry. The local manifest fetches it
from AOSP (`platform/prebuilts/clang/host/linux-x86`, branch
`main-kernel-2025`, pinned) into `prebuilts/clang/kernel/linux-x86` and links
`prebuilts/clang/host/linux-x86/clang-r536225` to it.

### 3. Android side (HABUILD SDK)

    hybris-patches/apply-patches.sh --mb
    source build/envsetup.sh
    breakfast beryllium
    make -j$(nproc) hybris-hal droidmedia libbiometry_fp_api libhidlshim_beryllium

`libhidlshim_beryllium` is a shim for the vendor qcrild, from the device
tree (`hidlshim/`). droid-hal packages it, and its build stops when the
library is missing: without it qcrild would not start.

The device tree's `vendorsetup.sh` sets the environment this needs:

- `TEMPORARY_DISABLE_PATH_RESTRICTIONS` (HADK FAQ);
- the security patch level of the LineageOS 17.1 base (the keymaster
  compares it with the boot image);
- the LLVM flags for the kernel.

The hybris patches are applied once, after the sync (HADK FAQ, hybris-16.0
and hybris-17.1); libhybris comes from the manifest.

### 4. Packages (Platform SDK)

    cd $ANDROID_ROOT
    hybris/mw/sailfish-fpd-community/rpm/copy-hal.sh
    rpm/dhd/helpers/build_packages.sh --droid-hal
    rpm/dhd/helpers/build_packages.sh --configs
    sb2 -t xiaomi-beryllium-aarch64 -m sdk-install -R zypper -n \
      --plus-repo $ANDROID_ROOT/droid-local-repo/beryllium in --allow-unsigned-rpm droid-config-beryllium
    sb2 -t xiaomi-beryllium-aarch64 -m sdk-install -R ssu dr adaptation-community
    rpm/dhd/helpers/build_packages.sh --mw        # answer "all"
    rpm/dhd/helpers/build_packages.sh --gg
    rpm/dhd/helpers/build_packages.sh --build=hybris/mw/sailfish-fpd-community --spec=rpm/droid-biometry-fp.spec
    rpm/dhd/helpers/build_packages.sh --build=hybris/mw/sailfish-fpd-community --spec=rpm/sailfish-fpd-community.spec
    rpm/dhd/helpers/build_packages.sh --version

The target has no repository for the local build, hence `--plus-repo`, as
`rpm/dhd/helpers/util.sh` does. droid-config brings the device's package
repository (see "Package repository and updates"); for a new release it does
not exist until this build is published, and zypper's failing refresh would
stop the build, so the target goes without it.

`copy-hal.sh` moves the fingerprint HAL library out of `out/` into the
fingerprint package sources (so that droid-hal does not ship it too); run it
after every Android build, before `--droid-hal`. To build the packages again
without a new Android build, first put the library back with
`make libbiometry_fp_api` in the HABUILD SDK: once `system/lib64` lacks it,
`copy-hal.sh` takes the 32-bit `system/lib` copy instead, without an error.

The fingerprint directory also holds `droid-fake-crypt.spec`. Leave it out:
this device has keymaster 3 and builds no fake_crypt.

### 5. LVM boot and recovery images (Platform SDK)

    rpm/dhd/helpers/build_bootimg_packages.sh
    sb2 -t xiaomi-beryllium-aarch64 -m sdk-install -R zypper -n in cryptsetup openssh-server openssh-clients
    sb2 -t xiaomi-beryllium-aarch64 -m sdk-install -R zypper -n --no-gpg-checks in \
      droid-local-repo/beryllium/droid-hal-beryllium-kernel-[0-9]*.rpm \
      droid-local-repo/beryllium/droid-hal-beryllium-kernel-modules-[0-9]*.rpm
    rpm/dhd/helpers/build_packages.sh --build=hybris/droid-hal-img-boot

The kernel packages are not in any target repository, hence the install
from the local repository.

### 6. Image (Platform SDK)

    ks=hybris/droid-configs/installroot/usr/share/kickstarts/Jolla-@RELEASE@-beryllium-@ARCH@.ks
    cp $ks $ks.published
    sed -i '/^repo --name=adaptation-community-beryllium-@RELEASE@ /d' $ks
    rpm/dhd/helpers/build_packages.sh --mic
    mv $ks.published $ks

The kickstart droid-config generates names the published package repository
(see "Package repository and updates"). `--mic` adds the local repository
under the same name, so the line comes out while it runs: the image then
holds the packages of this build only, and a release that is not published
yet does not stop mic on a missing repository.

`build_packages.sh --mic` returns 0 even when mic stops (for example on a
resolver problem); check its output for `Error` and that the zip below
exists. mic takes about an hour, most of it package scriptlets running under
emulation.

The result, `SailfishOScommunity-release-5.2.0.23-beryllium/`, holds a zip with
`sailfish.img001` (Android sparse image of the LVM userdata) and the boot and
recovery images. The kickstart's %pack step removes host SELinux labels from
the image, so building on an SELinux host such as Fedora is fine.

### Checking the result

    hybris/droid-configs/tools/check-image.sh

checks what an exit status cannot: that the zip holds the boot, recovery and
userdata images of `$RELEASE`, that the kickstart uses no other release, and
that the local packages carry the files the device needs (the 64-bit
fingerprint library, the qcrild shim and its init file, the package
repository for updates). It exits non-zero on any failure.

### Script

`hybris/droid-configs/tools/build-image.sh` runs sections 3 to 6 above,
nothing more, and ends with the check:

    cd $ANDROID_ROOT
    hybris/droid-configs/tools/build-image.sh patches    # HABUILD SDK, once after the sync
    hybris/droid-configs/tools/build-image.sh android    # HABUILD SDK
    hybris/droid-configs/tools/build-image.sh packages   # Platform SDK

This text stays the reference; the script only saves typing it.

### Building again

- Packages only, same release: run section 3's `make` line again (it is
  incremental, about ten minutes when nothing changed) and then sections 4 to 6.
  The `make` puts the fingerprint library back that `copy-hal.sh` moved
  away; skip it and the image gets the 32-bit library.
- Another release, in the same tree: the Android side is the same for every
  release, but the SDK and the local repository are not.
  1. Move `droid-local-repo/` aside (or delete it): packages of the old
     release have the same versions as the new ones.
  2. Replace the target: `sdk-assistant target remove xiaomi-beryllium-aarch64`,
     create the new release's tooling (`SailfishOS-<release>`) and the target
     from it as in section 1, and install python in the target again.
  3. Set `RELEASE` to the new release and run section 3's `make` line and
     sections 4 to 6.

  `check-image.sh` (or `build-image.sh packages`, which passes it the start
  time) reports packages left over from an earlier build.

### Package repository and updates

The device takes its adaptation packages from
https://sailfish-on-beryllium.github.io/repo/ (`<release>/<arch>/`), named in
`sparse/usr/share/ssu/repos.d/20-beryllium.ini` and enabled by
`sparse/usr/share/ssu/features.d/adaptation-community-beryllium.ini`. The image
builds in [beryllium-ci](https://github.com/sailfish-on-beryllium/beryllium-ci)
take them from there too. After a build has passed its check, publish its
packages into a checkout of
[sailfish-on-beryllium/repo](https://github.com/sailfish-on-beryllium/repo):

    hybris/droid-configs/tools/publish-repo.sh <repo-checkout>

then commit and push the checkout. On the device, an update to another
release is the usual `ssu re <release>` and `version --dup`.

## Installing

See [INSTALL.md](INSTALL.md). In short: LineageOS 17.1
`lineage-17.1-20210213-nightly-beryllium` as the Android base (system and
vendor, from the bootloader), then the Sailfish userdata image and the boot
image with fastboot. Tested with firmware MIUI V12.0.3.0.QEJMIXM, starting
from LineageOS 22.2. Never flash older xbl, abl or tz.

## Status

[DeviceChecklist.md](DeviceChecklist.md): what works and what does not, with the evidence.
[PORTING.md](PORTING.md): what the port changes compared to a plain HADK build, and why.
