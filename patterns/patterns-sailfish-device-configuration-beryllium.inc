# Feel free to disable non-critical HA parts during devel by commenting lines out
# Generated in hadk by executing: rpm/dhd/helpers/add_new_device.sh

%package -n patterns-sailfish-device-configuration-beryllium
Summary: Jolla Configuration beryllium
Requires: patterns-sailfish-device-configuration-common-beryllium
Requires: patterns-sailfish-device-adaptation-beryllium

# For devices with cellular modem. Those without one, please comment out:
Requires: patterns-sailfish-cellular-apps

# Early stages of porting benefit from these:
# Left out of the release image, as in Jolla's own xqbt52 configuration pattern
# (droid-config-sony-lena): it pulls in gdb, strace, valgrind, glibc debug info
# and libhybris-tests, 143 MB on root. They stay installable from the repositories.
#Requires: patterns-sailfish-device-tools

Requires: sailfish-content-graphics-z%{icon_res}

# For multi-SIM devices (beryllium has two modems, /ril_0 and /ril_1)
Requires: jolla-settings-networking-multisim

# For devices which support NFC
#Requires: jolla-settings-system-nfc
#Requires: nfcd-dbuslog-plugin
#Requires: nfcd-mce-plugin

# Introduced starting Sailfish OS 2.0.4.x:
# 3rd party accounts like Twitter, VK, cloud services, etc
Requires: jolla-settings-accounts-extensions-3rd-party-all

# Introduced starting Sailfish OS 2.1.1.26
# Required for Jolla Store Access
Requires: patterns-sailfish-consumer-generic

# For Mozilla location services (online)
Requires: geoclue-provider-mlsdb

# Devices with 2G or more memory should also include this booster
# to improve camera startup times and the like
#Requires: mapplauncherd-booster-silica-qt5-media

%description -n patterns-sailfish-device-configuration-beryllium
Pattern with packages for beryllium configurations

%files -n patterns-sailfish-device-configuration-beryllium
