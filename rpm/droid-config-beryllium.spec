# From droid-configs-device/droid-config-@DEVICE@.spec.template (DCD_PIN).
# Macros are documented in ../droid-configs-device/droid-configs.inc.

%define device beryllium
%define vendor xiaomi

%define vendor_pretty Xiaomi
%define device_pretty Poco F1

# Community HW adaptations need this
%define community_adaptation 1

# hadk-faq README.rst:324 (hybris-17.1)
%define android_version_major 10

# 1.0 = 245 ppi, 0.25 steps. Panel dtsi: 1080 px over 68 mm = 403 ppi -> 1.65
# -> 1.75. Cosmetic; revisit on the device.
%define pixel_ratio 1.75

# sparse/ carries a bionic library (the qcrild shim, built by hidlshim/build.sh).
# Its libc.so/libdl.so needs are met by the Android base, not by rpm packages,
# so keep rpm's ELF dependency generator off that tree, as droid-hal-device.inc
# does for the droid-hal packages.
%define __requires_exclude_from ^%{_libexecdir}/droid-hybris/.*$
%define __provides_exclude_from ^%{_libexecdir}/droid-hybris/.*$

# Bluetooth calls (HFP/HSP audio gateway): droid-configs.inc ships ofono's noplugin.conf with
# bluez5, hfp_ag_bluez5, hfp_bluez5 and dun_gw_bluez5 excluded; a device re-enables the ones
# it needs. Same two lines as the OnePlus 6 port (droid-config-enchilada.spec:18-19) and
# the Pixel 3 port (droid-config-halium-blueline.spec:10-11).
%define ofono_enable_plugins bluez5,hfp_ag_bluez5
%define ofono_disable_plugins bluez4,dun_gw_bluez4,hfp_ag_bluez4,hfp_bluez4,dun_gw_bluez5,hfp_bluez5

# droid-hal-configs sparse/etc/ofono/binder.conf (1b6bc51) replaces the file
# owned by ofono-configs-binder (also provides ofono-configs). Per
# droid-configs.inc:32-39 provide the package; obsolete it so an installed copy
# is replaced instead of a file conflict.
Provides: ofono-configs-binder
Provides: ofono-configs
Obsoletes: ofono-configs-binder

%include droid-configs-device/droid-configs.inc
%include patterns/patterns-sailfish-device-adaptation-beryllium.inc
%include patterns/patterns-sailfish-device-configuration-beryllium.inc

# Waydroid (Android apps in an LXC container): optional device glue, not in
# any pattern, so the image has no Waydroid footprint and no chum dependency.
# Shape from droid-config-pdx246 (its waydroid subpackage). The files are in
# sparse/ and listed in packaged-in-main-spec.files.
%package waydroid
Summary: Waydroid integration for the Xiaomi Poco F1
Requires: waydroid
Requires: waydroid-gbinder-config-hybris
Recommends: waydroid-runner

%description waydroid
Device glue for Waydroid on the Xiaomi Poco F1: starts the vendor vibrator
HAL, without which Android's system_server in the container hangs, and a
check that keeps the container off the phone's own binder nodes. Masks the
system-wide dnsmasq (Waydroid runs its own) and lxc@multi-user. Needs the
kernel's puddlejumper, vndpuddlejumper and hwpuddlejumper binder devices.

%files waydroid
%defattr(-,root,root,-)
/usr/libexec/beryllium-waydroid
/usr/libexec/droid-hybris/system/etc/init/waydroid_beryllium.rc
%dir /usr/lib/systemd/system/waydroid-container.service.d
/usr/lib/systemd/system/waydroid-container.service.d/50-beryllium.conf
# lxc enables its template lxc@.service without an instance, so systemd starts
# lxc@multi-user.service at every boot and it fails ("No container config
# specified", boot 28). A link to /dev/null masks that one instance (as pdx246).
/usr/lib/systemd/system/lxc@multi-user.service

%post waydroid
systemctl daemon-reload || :
systemctl reset-failed lxc@multi-user.service >/dev/null 2>&1 || :
# Waydroid starts its own dnsmasq on its bridge; the system-wide dnsmasq.service
# (enabled by the chum dnsmasq package) holds port 53 on all addresses first:
# "dnsmasq: failed to create listening socket for 192.168.240.1: Address
# already in use", session start fails (boot 28). Sailfish uses
# systemd-resolved for DNS and udhcpd for tethering. As pdx246.
systemctl mask --now dnsmasq.service >/dev/null 2>&1 || :

%postun waydroid
if [ $1 -eq 0 ] ; then
  systemctl unmask dnsmasq.service >/dev/null 2>&1 || :
fi
systemctl daemon-reload || :
