#!/bin/sh
# Preinit oneshot, registered by droid-hal-beryllium-img-boot when it is
# upgraded or reinstalled (droid-hal-device-img-boot.inc): writes the new
# hybris-boot.img to the boot partition, so a kernel or initrd update reaches
# the phone. Non-A/B: one boot partition. As in droid-config-sony-lena.
/usr/sbin/flash-partition boot /boot/hybris-boot.img
