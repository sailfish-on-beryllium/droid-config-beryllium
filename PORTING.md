# Porting notes: Xiaomi Poco F1 (beryllium)

What this port changes compared to a plain HADK build, and why. Each entry
gives the symptom as it showed in the logs, the cause, where the fix lives, and
whether it is specific to this device or would help other ports too.

- **Device**: only this phone, or this phone's vendor image.
- **General**: any port with the same base or the same kind of hardware
  (named in the entry); candidates to offer upstream.

The full reasoning is in the files themselves: every sparse file and spec
section carries a comment with the log line that showed the problem, and the
kernel, device and fork commits have the same in their messages. This document
is the index. What works is in [DeviceChecklist.md](DeviceChecklist.md).

## Base

- Android base: LineageOS 17.1 (Android 10) on `/system` and `/vendor`,
  hybris-17.1. Sailfish OS in the Jolla LVM layout on `userdata` (VG
  `sailfish`, LVs `root` and `home`).
- Kernel: LineageOS 22.2's `android_kernel_xiaomi_sdm845` (4.9.337, the stable
  updates after 4.9.264 of the 17.1 branch), built with clang r536225, on the
  17.1 userspace. Configuration: `arch/arm64/configs/beryllium_defconfig` in
  the kernel repository, a savedefconfig of `vendor/xiaomi/mi845_defconfig`,
  `vendor/xiaomi/beryllium.config` and the Sailfish OS fragment
  (mer-kernel-check requirements, hybris-boot init script, bluebinder,
  sailjail, Waydroid binder devices, `PM_AUTOSLEEP`).
- Both touchscreen drivers (Focaltech FTS and Novatek NT36XXX) stay built in:
  units ship with either controller.
- Firmware: tested with MIUI V12.0.3.0.QEJMIXM. The port never writes
  firmware partitions.

## Kernel

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| With autosleep, ~7 suspend attempts a second, ~30 % asleep; "Wakeup pending", last wakeup source eventpoll | Aborted suspends re-evaluate the thermal zones; zones on the `user_space` governor without `wake-capable-sensor` send a uevent each time, which the vendor `hvdcp_opti` daemon receives with EPOLLWAKEUP | Kernel: "ARM: dts: qcom: beryllium: mark the user_space thermal zones wake capable" (the property sdm845.dtsi and the MTP/QRD/CDP boards already use) | Device (Xiaomi DT) |
| Speaker calibration lost: "msm_audio_ion_import: ion import dma buffer failed" | `cal_utils_alloc_cal()` re-imports the fd number stored by the first allocating process | Kernel: "dsp: audio_cal_utils: use the caller's mem_handle on realloc" | General (QC audio techpack) |
| Wi-Fi stays on the driver's country (CN) while the global regulatory domain follows the user's | User regulatory hints never reached a self-managed wiphy | Kernel: backports of mainline c82c06ce43d3 and 8772eed9a95a (cfg80211) | General (qcacld on 4.9) |

## Boot, partitions and mounts

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| hybris-boot cannot map the Android mount points to partitions | No fixup-mountpoints entry for beryllium (`modemst1`, `modemst2` and `persistbak` must come before their shorter prefixes `modem` and `persist`) | hybris-boot: "Add fixup-mountpoints for beryllium" | Device |
| `ro.hybris.battery.capacity` empty on a clean tree | `XMLLINT` points at a host tool that is not built yet when make parses | hybris-boot: "Fall back to the system xmllint when the host tool is not built yet" | General (hybris-17.1 on a clean tree) |
| `/system` has the wrong layout | LineageOS 17.1 system.img is system-as-root | `sparse/usr/lib/systemd/system/system_root.mount`, `system.mount` (binds the inner `/system`, as makefstab does for a root partition) | General (system-as-root bases) |
| `droid-bootctl` fails: "Error getting bootctrl module.", exit 70 | The phone is non-A/B | `droid-bootctl.service.d/50-ab-only.conf`: run only with a slot suffix | General (non-A/B) |
| A kernel or initrd update never reached the boot partition | No `flash-bootimg.sh` for the preinit oneshot that img-boot registers | `sparse/var/lib/platform-updates/flash-bootimg.sh` and `sparse/var/lib/flash-partition/device-info` (only `boot` mapped), as droid-config-sony-lena | Device (the map) |
| An OS upgrade stopped: "needs 27MB more space on the / filesystem" | Default root LV of 2500 MB | droid-hal-img-boot-beryllium: `lvm_root_size 5000`, as Jolla's Xperia 10 III | General (new installs) |
| SELinux | hybris-17.1 keeps it enabled and permissive | device repo: "Boot with SELinux permissive"; sony-seine `sparse/etc/selinux` files (HADK FAQ, hybris-17.1) | General (hybris-17.1) |

## Build

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| `cp: cannot stat .../com.android.runtime.release/lib/bionic/libdl_android.so` in droid-hal `%install` | On Android 10 the runtime apex carries only libc, libm and libdl | droid-hal-device: "dhd: Copy from the runtime apex only the libraries it provides" | General (Android 10) |
| mer-kernel-check ERROR that no config satisfies on NETFILTER_XT_MATCH_QTAGUID | Android 10 common 4.9 kernels dropped xt_qtaguid for xt_owner | mer-kernel-check: "Make NETFILTER_XT_MATCH_QTAGUID optional" | General (Android 10 4.9 kernels) |
| Soong: module "soong-clang-prebuilts" already defined | The AOSP clang repo brings its own Android.bp | local_manifests: "Keep Soong out of the kernel clang repo" (`.find-ignore`) | General |

## Display and graphics

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| Every SDM atomic commit failed with EACCES | The QPA plugin also opened the vendor hwcomposer in-process and took DRM master | `sparse/var/lib/environment/compositor/droid-hal-device.conf`: `QT_QPA_FORCE_HWC2` (as the OnePlus 6 port) | General (SDM845) |
| Boot splash and lipstick fight over the display | yamui draws through DRM; lipstick needs hwc | `sparse/etc/mce/60-compositor-beryllium.ini` (compositor handoff, service `vendor.hwcomposer-2-3`) | Device (service name) |
| Notch and rounded corners | From the LineageOS overlay: cutout 540x86 centred, top radius 104 px | `sparse/etc/dconf/db/vendor.d/screen-config.txt` | Device |
| UI scale | The template rule: 403 ppi / 245 = 1.65, nearest 0.25 step | `pixel_ratio 1.75` in the spec (same as Jolla's Xperia 10 III) | Device |
| `vendor.vppservice` and `vendor.cdsprpcd` retry `/dev/adsprpc-smd` ~9 times a second, flooding the kernel log | The 4.9.337 kernel refuses the non-secure channel; nothing in Sailfish uses them | `disabled_services_beryllium.rc` | Device (vendor image + kernel) |
| `mm-pp-dpps` restarted every 5 s: "Failed to initialize DPPS, ret = -22" | Exits on start; init restarts it | `ppd_oneshot_beryllium.rc` (oneshot, as the Pixel 3 port) | Device |
| `libandroidicu` not found for minimedia/minisf | No linker section for their directory | `sparse/usr/libexec/droid-hybris/system/etc/ld.config.29.txt` | General (hybris-17.1) |

## Audio

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| "Failed to load audio hw module audio.primary" | `libaudioroute.so` is only in `/system/lib64/vndk-29`, not on libhybris' search path | `pulseaudio.service.d/50-beryllium-vndk.conf` | General (LineageOS 17.1 bases) |
| Calibration broken by a second HAL instance | init.qcom.rc redefines `vendor.audio-hal-2-0` with `override`, so the generic disable is ignored | `disabled_services_beryllium.rc` | Device (vendor image) |
| Speaker silent after boot | The TAS2559 amplifier asks for `tas2559_uCDSP.bin` once, before `/vendor` is mounted on the LVM boot | `sparse/usr/bin/droid/droid-load-firmware.sh` waits for `/vendor` (at most 20 s) | Device |
| Video recording blocked | minimedia blocked on `media.audio_flinger` | pattern: `audiosystem-passthrough-dummy-af` | General (Qualcomm, Android 9 and later) |

## Telephony and networking

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| qcrild aborts (libhidl `CHECK data[size] == '\0'`) on a diverted IMS call (voicemail, forward on no reply) with 4G calling on | The vendor RIL's `convertCallV13ToV12` copies `historyInfo` with the destination's size | `libhidlshim_beryllium` in the device repo ("Add a hidl_string shim for the vendor qcrild"), preloaded by `qcrild_beryllium.rc`; droid-hal stops the build if it is missing. An ofono-binder-plugin-ext-qti change that takes the @1.3 call list is prepared, to be offered upstream; the shim stays until a release carries it | Device (vendor RIL); the plugin change is general |
| No modems in ofono | No RIL transport | pattern: `ofono-binder-plugin`, `ofono-binder-plugin-ext-qti` (as the OnePlus 6 port) | General (QTI) |
| Mobile data: "unable to get dsi hndl" | netmgrd waits for INetd, and netd does not run on hybris | pattern: `dummy_netd` (as the Pixel 3 port) | General |
| Bluetooth calls: no HFP audio gateway | droid-configs.inc disables ofono's bluez5 plugins | spec: `ofono_enable_plugins bluez5,hfp_ag_bluez5` | General |
| No wlan0 | qcacld is built in and only starts when "ON" is written to `/dev/wlan` | `wlan-driver-on.service` | Device (built-in qcacld) |
| Scheduled scans fail on a second station interface | The qcacld ini creates `wlan1` | `sparse/etc/connman/main.conf.d/99-beryllium.conf` (as the Pixel 3 port) | General (qcacld) |
| Wi-Fi drops the station on every suspend; 3 % asleep with Wi-Fi on | No WoWLAN configured | pattern: `sailfish-connman-plugin-suspend` (95.7 % asleep with it) | General (newer Qualcomm) |
| systemd-resolved: EACCES on every DNS socket | `CONFIG_ANDROID_PARANOID_NETWORK`: only group inet may open IP sockets | `systemd-resolved.service.d/50-inet.conf` | General (Android kernels) |
| USB to a PC treated as a charger ("USB -> USB_DCP"); RNDIS function missing | The wrong extcon wins; no QC RNDIS on this kernel | `sparse/etc/usb-moded/90-device-specific-config.ini` (from the Ubuntu Touch port) | Device |

## Bluetooth, sensors, fingerprint, camera

| Symptom | Cause | Fix | Scope |
|---|---|---|---|
| bluebinder failed: "Start request repeated too quickly" | The BT HAL registers a few seconds after init says running | `bluebinder.service.d/50-restart-delay.conf` | General |
| No Bluetooth address | None of the usual properties is set; the WCN3990 carries its own | `sparse/usr/bin/droid/droid-get-bt-address.sh` reads it from hci0 | Device |
| sensorfwd: 'Plugin not available: "stepcounteradaptor"' | Nothing mapped the installed adaptor | `sparse/etc/sensorfw/primaryuse.conf`, `60-present-sensors.conf` | General |
| fpd: 'library ... not found', SIGSEGV | `android.hardware.biometrics.fingerprint@2.1.so` is only in `vndk-29` | `sailfish-fpd-community.service.d/50-vndk.conf` | General (LineageOS 17.1 bases) |
| Fingerprint HAL: SYS_EINVAL from setActiveGroup | The LineageOS HAL writes to `/data/vendor_de/<uid>`, which only Android creates | `sparse/etc/tmpfiles.d/fpd-vendor-de.conf` | General (LineageOS sdm845 HAL) |
| No flash control in the camera app | jolla-camera ships no flash value lists | `sparse/etc/dconf/db/vendor.d/jolla-camera-hw.txt` (as the OnePlus 6 port) | General |

## Package repository and updates

- The adaptation packages and their updates come from this port's own package
  repository (`sparse/usr/share/ssu/repos.d/20-beryllium.ini`), with the board
  mapping in `sparse/usr/share/ssu/board-mappings.d` (the generated one would
  name Jolla's store repository) and the community common repository in the
  feature file. `provides_own_board_mapping` in the spec.
- The image is built from the published packages only; see README "Package
  repository and updates" and beryllium-ci.

## Optional: Waydroid

`droid-config-beryllium-waydroid`, in no pattern. Without it the image has no
Waydroid footprint. It starts the vendor vibrator HAL, without which
system_server in the container hangs. It also keeps the container off the
phone's own binder nodes (`check-config`, idea from droid-config-pdx246), and
masks `lxc@multi-user` and the system-wide dnsmasq. Waydroid is not supported
by Sailfish OS and is not part of the release tests.

## Changes to shared components

Carried in forks until offered upstream:

| Component | Change |
|---|---|
| mer-hybris/droid-hal-device | Copy from the runtime apex only the libraries it provides |
| mer-hybris/hybris-boot | fixup-mountpoints for beryllium; system xmllint fallback |
| mer-hybris/mer-kernel-check | NETFILTER_XT_MATCH_QTAGUID optional |
| mer-hybris/local_manifests | `beryllium.xml`; clang r536225 with `.find-ignore` |
| ofono-binder-plugin-ext-qti | @1.3 call list (prepared, not yet offered) |
| kernel (LineageOS) | the three kernel fixes above |
