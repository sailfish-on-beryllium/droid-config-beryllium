# From droid-configs-device/droid-config-@DEVICE@.spec.template.
# Macros are documented in ../droid-configs-device/droid-configs.inc.

%define device beryllium
%define vendor xiaomi

%define vendor_pretty Xiaomi
%define device_pretty Poco F1

# Community HW adaptations need this
%define community_adaptation 1

# The board mapping is in sparse/usr/share/ssu/board-mappings.d: the generated
# one names adaptation-repos, which ssu resolves to Jolla's store repository.
# The adaptation repository is in sparse/usr/share/ssu/repos.d instead.
%define provides_own_board_mapping 1

# hadk-faq README.rst, section hybris-17.1
%define android_version_major 10

# The rule of the droid-config spec template: 1.0 is the Jolla phone's 245 ppi,
# a device takes its ppi compared to that, in 0.25 steps. The Poco F1 panel is
# 1080x2246 on 6.18" = 403 ppi; 403/245 = 1.65, nearest step 1.75. The same value
# as Jolla's Xperia 10 III (droid-config-xqbt52, 457 ppi -> 1.87 -> 1.75).
%define pixel_ratio 1.75

# Bluetooth calls (HFP/HSP audio gateway): droid-configs.inc ships ofono's noplugin.conf with
# bluez5, hfp_ag_bluez5, hfp_bluez5 and dun_gw_bluez5 excluded; a device re-enables the ones
# it needs. Same two lines as the OnePlus 6 port (droid-config-enchilada) and
# the Pixel 3 port (droid-config-halium-blueline).
%define ofono_enable_plugins bluez5,hfp_ag_bluez5
%define ofono_disable_plugins bluez4,dun_gw_bluez4,hfp_ag_bluez4,hfp_bluez4,dun_gw_bluez5,hfp_bluez5

# droid-hal-configs sparse/etc/ofono/binder.conf replaces the file owned by
# ofono-configs-binder (also provides ofono-configs). As droid-configs.inc
# describes, provide the package; obsolete it so an installed copy is replaced
# instead of a file conflict.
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
# specified"). A link to /dev/null masks that one instance (as pdx246).
/usr/lib/systemd/system/lxc@multi-user.service

%post waydroid
systemctl daemon-reload || :
systemctl reset-failed lxc@multi-user.service >/dev/null 2>&1 || :
# Waydroid starts its own dnsmasq on its bridge; the system-wide dnsmasq.service
# (enabled by the chum dnsmasq package) holds port 53 on all addresses first:
# "dnsmasq: failed to create listening socket for 192.168.240.1: Address
# already in use", session start fails. Sailfish uses
# systemd-resolved for DNS and udhcpd for tethering. As pdx246.
systemctl mask --now dnsmasq.service >/dev/null 2>&1 || :

%postun waydroid
if [ $1 -eq 0 ] ; then
  systemctl unmask dnsmasq.service >/dev/null 2>&1 || :
fi
systemctl daemon-reload || :
