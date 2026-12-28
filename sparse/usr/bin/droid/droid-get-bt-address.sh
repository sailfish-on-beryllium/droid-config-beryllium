#!/bin/sh
# called by bluebinder_post.sh (bluebinder package) before it looks
# for ro.bt.bdaddr_path / ro.vendor.bt.bdaddr_path /
# persist.vendor.service.bdroid.bdaddr, none of which this device sets. The
# WCN3990 controller already carries its own address (from NV) once
# bluebinder has brought it up, so take it from hci0.
# Exits 0 without writing anything if no address can be read; the post
# script then reports its usual error.
mkdir -p /var/lib/bluetooth
for i in 1 2 3 4 5; do
    addr=$(cut -d' ' -f1 /sys/kernel/debug/bluetooth/hci0/identity 2>/dev/null)
    case "$addr" in
        ""|00:00:00:00:00:00) sleep 1 ;;
        *) echo "$addr" > /var/lib/bluetooth/board-address; exit 0 ;;
    esac
done
exit 0
