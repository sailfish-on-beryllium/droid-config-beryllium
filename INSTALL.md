# Installing Sailfish OS on the Xiaomi Poco F1 (beryllium)

This replaces Android on the phone. Everything on it is erased: apps, data,
the internal storage. Read the whole guide before you start.

Each step says whether it has been run on a Poco F1 for this port
(**tested**) or not yet (**untested**).

## What you need

- A Poco F1 with an unlocked bootloader.
- Firmware MIUI **V12.0.3.0.QEJMIXM**. This is the firmware LineageOS 22.2
  also requires, so a phone that runs LineageOS 22.2 as its wiki describes
  has it. Never flash an older firmware (xbl, abl, tz): that is the one
  realistic way to brick this phone. This port flashes no firmware.
- A Linux PC with `fastboot` and `adb` (Android platform-tools), `python3`,
  `unzip` and the `brotli` command-line tool.
- The LineageOS 17.1 build the port is made for, as the Android base:
  `lineage-17.1-20210213-nightly-beryllium-signed.zip`
  (808541497 bytes, SHA1 `61f3f32f927f318dc800c6185dedcd282caa0450`).
  download.lineageos.org no longer has it; a copy is at
  <https://archive.org/download/lineageos20210217/roms/beryllium/20210213/>.
- The Sailfish OS image zip for beryllium.
- `tools/los-base-images.py` from this repository.

Partitions this guide writes: `system`, `vendor`, `userdata`, `boot`.
Nothing else. The port never writes `modemst1`, `modemst2`, `fsg`, `fsc` or
`persist` (your IMEI and calibration data live there). If you have a way to
back those up before you start, do it.

## 1. Check the downloads (tested)

    sha1sum lineage-17.1-20210213-nightly-beryllium-signed.zip
    unzip Sailfish_OS-*-beryllium-*.zip
    (cd Sailfish_OS-*-beryllium-*/ && md5sum -c md5.lst)

The SHA1 must be the one above, and every line of `md5sum -c` must say `OK`.
Run the commands of steps 2 to 4 from this same directory.

## 2. Make the Android base images (tested)

The LineageOS zip is an OTA package, not fastboot images. Turn it into
`system.img` and `vendor.img`:

    python3 tools/los-base-images.py \
        lineage-17.1-20210213-nightly-beryllium-signed.zip base "$(command -v brotli)"

The script stops with an error if anything does not add up. A good run ends
with these sizes:

    system.img  3221225472 bytes
    vendor.img  1073741824 bytes

## 3. Boot into the bootloader (tested)

Switch the phone off. Hold **Volume down + Power** until the FASTBOOT
screen appears, then connect the USB cable. Or, from a running Android with
USB debugging on: `adb reboot bootloader`.

    fastboot getvar product

must answer `product: beryllium`, and

    fastboot getvar is-userspace

must fail with `Variable Not found` (the bootloader). fastbootd would answer
`yes`.

Use the bootloader, not "fastbootd". LineageOS 18.1 and newer on this phone
use retrofit dynamic partitions, kept on the physical `system`, `vendor` and
`cust` partitions, and their recovery can offer a userspace fastboot
(fastbootd, also reached with `fastboot reboot fastboot`) that flashes into
those dynamic partitions. LineageOS 17.1 uses plain `system` and `vendor`
partitions, which the bootloader writes as such. (untested: what fastbootd
does with these images.)

## 4. Flash the Android base (tested)

    fastboot flash system base/system.img
    fastboot flash vendor base/vendor.img

`fastboot` reports "skip copying system image avb footer" and "Invalid
sparse file format at header magic". Both are expected. The second only
says these are plain images, not sparse ones. The first: the partitions are 16 KiB smaller than the images, and that last
16 KiB of the images is empty.

This removes the dynamic-partition metadata of LineageOS 18.1+ from these
partitions. Going back to a newer LineageOS later is a full reinstall of
that LineageOS (see below).

## 5. Flash Sailfish OS (tested)

From the unpacked Sailfish directory:

    fastboot flash userdata sailfish.img001
    fastboot flash boot hybris-boot.img
    fastboot reboot

The first boot takes longer than later ones and ends in the setup wizard.

If you want to try the image before you write `boot`, start it from RAM
instead: `fastboot boot hybris-boot.img`. The phone then starts Sailfish
once, and the next reboot starts what is in `boot` again.

## 6. After the first boot

- Developer mode (Settings → Developer tools) gives ssh access over USB and
  wifi.
- What works and what does not: [DeviceChecklist.md](DeviceChecklist.md).

## Recovery

`hybris-recovery.img` is the Sailfish recovery. Start it from RAM, never
flash it:

    fastboot boot hybris-recovery.img

It brings up a network over USB; the menu is at `telnet 10.42.66.66`
(shell, fsck, sshd, reboot). (tested: boot and shell. untested: its factory
reset. This port has no factory image yet; do not use option 1.)

## Going back to Android (untested)

Install LineageOS 22.2 as described on its wiki page for beryllium. That
installs its own recovery and recreates the dynamic partitions.

## Where this was tested

On one Poco F1 with MIUI V12.0.3.0.QEJMIXM firmware, from a fresh
LineageOS 22.2 installation (lineage-22.2-20261222-nightly, installed as its
wiki describes, data formatted), steps 1 to 5 as written above. Step 2 was
run with a brotli built from the Android tree, not a distribution package.
