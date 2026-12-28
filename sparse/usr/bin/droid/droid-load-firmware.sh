#!/bin/sh

FIRMWARE_FOLDERS="/system/etc/firmware/ /odm/firmware/ /vendor/firmware/ /firmware/image/ /vendor/firmware_mnt/image/"

log() {
    logger -p daemon.info -t firmware "$@"
}

log "Attempting to load firmware $FIRMWARE for $DEVPATH"
# beryllium: the TAS2559 speaker amplifier probes ~1 s before
# /vendor is mounted on the LVM boot, asks for tas2559_uCDSP.bin once and never retries,
# so the request failed here and the speaker stayed silent. Wait for the /vendor
# mount (at most 20 s) before searching the firmware folders.
i=0
while [ $i -lt 100 ] && ! grep -q ' /vendor ' /proc/mounts; do
    sleep 0.2
    i=$((i + 1))
done
[ $i -gt 0 ] && log "Waited $i x 0.2 s for /vendor before looking for $FIRMWARE"

if [ -e /sys$DEVPATH/loading ]; then
    for folder in $FIRMWARE_FOLDERS; do
        if [ -e "$folder/$FIRMWARE" ]; then
            log "Loading firmware $folder/$FIRMWARE"

            echo 1 > /sys$DEVPATH/loading
            cat "$folder/$FIRMWARE" > /sys$DEVPATH/data
            echo 0 > /sys$DEVPATH/loading

            log "Loaded firmware $FIRMWARE"
            exit 0
        fi
    done

    log "Failed to find firmware $FIRMWARE for $DEVPATH"
    echo "\-1" > /sys$DEVPATH/loading
    exit 1
else
    log "Failed to find /sys$DEVPATH/loading, could not load $FIRMWARE."
    exit 1
fi

