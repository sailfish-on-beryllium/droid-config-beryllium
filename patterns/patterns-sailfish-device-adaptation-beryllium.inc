# Feel free to disable non-critical HA parts during devel by commenting lines out
# Generated in hadk by executing: rpm/dhd/helpers/add_new_device.sh

%package -n patterns-sailfish-device-adaptation-beryllium
Summary: Jolla HW Adaptation beryllium
Requires: droid-hal-beryllium
Requires: droid-hal-beryllium-img-boot
Requires: droid-hal-beryllium-img-recovery
# Kernel modules: deliberately NOT required. build_packages.sh -i
# runs "mic create fs" (rootfs tarball) when this file has a line starting with
# "Requires: droid-hal-beryllium-kernel-modules", and "mic create loop" (the
# root.img/home.img that kickstart/pack/beryllium/hybris turns into the LVM image
# sailfish.img001) otherwise. droid-hal-beryllium-img-boot ships /lib/modules and
# provides/obsoletes the kernel-modules package anyway. Same as pdx246.
#Requires: droid-hal-beryllium-kernel-modules
# simg2img for flash-partition (on-device updates of the boot images)
Requires: droid-hal-beryllium-tools
Requires: droid-config-beryllium-sailfish
Requires: droid-config-beryllium-pulseaudio-settings
Requires: droid-config-beryllium-policy-settings
Requires: droid-config-beryllium-preinit-plugin
Requires: droid-config-beryllium-flashing
Requires: droid-config-beryllium-bluez5
Requires: droid-hal-version-beryllium

# Hybris packages
Requires: libhybris-libEGL
Requires: libhybris-libGLESv2
Requires: libhybris-libwayland-egl

# Telephony: without these ofono has no RIL transport; same as the
# SDM845 OnePlus 6 port (droid-config-enchilada .../patterns-sailfish-device-
# adaptation-enchilada.inc:32-34). Verified on SD boot 12: /ril_0 + /ril_1.
Requires: ofono-binder-plugin
Requires: ofono-binder-plugin-ext-qti
# Mobile data: netmgrd waits for an INetd HIDL service; netd does not
# run on hybris, so without this qcrild fails with "unable to get dsi hndl".
# Same as droid-config-halium-blueline patterns :26.
Requires: dummy_netd
# Suspend with wifi on: cfg80211 drops the station on every
# suspend unless WoWLAN is configured; this connman plugin sets it on mce
# display events. Measured: 3 % asleep without, 95.7 % with. Same as pdx246
# ("newer Qualcomm devices") and blueline. Package in Jolla repo adaptation-common.
Requires: sailfish-connman-plugin-suspend
# Boot splash (polish): yamui shows the Sailfish logo until lipstick takes
# over; needs etc/mce/60-compositor-beryllium.ini for the hwc handoff.
Requires: yamuisplash
# WireGuard VPN: kernel has CONFIG_WIREGUARD=y; SFOS only offers it
# in Settings > VPN when these two are installed.
Requires: connman-plugin-vpn-wireguard
Requires: jolla-settings-networking-plugin-vpn-wireguard

# For Bluetooth: Android BT HAL <-> BlueZ via /dev/vhci; same as the
# OnePlus 6 port (patterns-sailfish-device-adaptation-enchilada.inc:100-101).
Requires: bluebinder

# Sensors
Requires: hybris-libsensorfw-qt5

# Vibra
Requires: ngfd-plugin-native-vibrator
Requires: libngf-qt5-qtfeedback

# Needed for /dev/touchscreen symlink
Requires: qt5-plugin-generic-evdev

Requires: pulseaudio-modules-droid
Requires: pulseaudio-modules-droid-hidl

# The -dummy-af is needed for newer devices that run the main
# audiosystem-passthrough in qti mode (e.g. >=Android 9 Qualcomm),
# to fix non-responding Camera app and/or voice during a phone call:
# Enabled: minimedia blocked video recording on media.audio_flinger.
Requires: audiosystem-passthrough-dummy-af

# for audio recording to work:
Requires: qt5-qtmultimedia-plugin-mediaservice-gstmediacapture

# These need to be per-device due to differing backends (fbdev, eglfs, hwc, ..?)
Requires: qt5-qtwayland-wayland_egl
Requires: qt5-qpa-hwcomposer-plugin
Requires: qtscenegraph-adaptation

# For hybris devices with droidmedia, see HADK pdf for more information
Requires: gstreamer1.0-droid
Obsoletes: gmp-droid

# Flashlight top-menu toggle; uses droidcamsrc video-torch.
Requires: jolla-settings-system-flashlight

# Fingerprint: built from hybris/mw/sailfish-fpd-community (FPD_PIN).
Requires: droid-biometry-fp
Requires: sailfish-fpd-community

# This is needed for notification LEDs
Requires: mce-plugin-libhybris

# USB mode controller
Requires: usb-moded

# hammerhead, grouper, and maguro use this in scripts, so include for all
Requires: rfkill

# enable device lock and allow to select untrusted software
# fingerprint-capable variant (as droid-config-enchilada, OnePlus 6); replaces
# jolla-devicelock-daemon-encsfa (conflicts), same encsfa lock storage.
Requires: sailfish-devicelock-fpd

# Enable home encryption (installed by hand on the LVM image, home converted to
# LUKS and unlocked after a cold start). -homecopy is not required by the main package,
# but the run used org.sailfishos.HomeCopyService, so it is listed explicitly.
Requires: sailfish-device-encryption
Requires: sailfish-device-encryption-homecopy

# For GPS
Requires: geoclue-provider-hybris

# For FM radio on some QCOM devices
#Requires: qt5-qtmultimedia-plugin-mediaservice-irisradio
#Requires: jolla-mediaplayer-radio

# NFC support
# 1. binder plugin requires Android 8 or a newer base
# 2. pn54x plugin talks directly to pn54x driver
# These plugins are mutually exclusive, you need to pick one:
#Requires: nfcd-binder-plugin
#Requires: nfcd-pn54x-plugin

%description -n patterns-sailfish-device-adaptation-beryllium
Pattern with packages for beryllium HW Adaptation

%files -n patterns-sailfish-device-adaptation-beryllium
