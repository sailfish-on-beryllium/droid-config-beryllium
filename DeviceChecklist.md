Device Checklist — Xiaomi Poco F1 (beryllium), Sailfish OS 5.1.0.11 and 5.2.0.23, hybris-17.1
===============================================================================================

Based on the UBports device checklist (kept at the end, unchanged, for reference) and adapted
to Sailfish OS. All results are from the internal installation: LineageOS 17.1 /system and
/vendor, Sailfish in the Jolla LVM layout in `userdata`, boot image in the boot partition.
Last reviewed 2027-01-01.
The fixes behind these results are listed in [PORTING.md](PORTING.md).

Legend
------

Status: ✅ works, 🟡 works with a caveat, ❌ does not work, ⬜ not tested, ➖ not applicable,
⏳ test running. A `†` marks a result that depends on a fix that is in the repositories but not
yet in a built image; the note says which.

Evidence:
- **[user]**: a tester confirmed it on the device (heard, seen, used), with the date where known.
- **[log]**: shown by the system logs (journal, dmesg or logcat) or by a command's output on
  the device.
- **[user + log]**: both.

Rule: a test point moves to ✅ only with a tester's confirmation or a log line that shows it.
Anything without evidence in the table is **not verified**.

Status table
------------

| Area | Test point | Status | Note |
|---|---|:-:|---|
| Actors | Manual brightness | ✅ | [user 2026-12-24]; 13 rejected backlight writes at boot |
| Actors | Notification LED | 🟡 | software path verified: mce drives /sys/class/leds/white (patterns 1..111 and back to 0; a breathing pattern while charging) [log]. The LED of the test unit is broken, so the light itself is unverified |
| Actors | Torchlight | ✅ | works [user 2026-12-25]. From 5.2: droidmedia-flashlight switches the LED through the camera HAL torch mode without a camera preview (logcat "CameraService: Torch for camera id 0 turned on for client" = droidmedia-flashlight), toggles about 0.5 s apart [user + log 2027-01-01] |
| Actors | Vibration | ✅ | kernel vibrator state toggled 48 pulses of 40-110 ms during UI taps; user felt it |
| Bluetooth | Driver loaded at startup | ✅ | hci0, bluebinder, bluetooth active [log] |
| Bluetooth | Enable/disable and flight mode | ✅ | on/off [user + log 2026-12-25]; flight mode: BT soft-blocked at 10:31:18 and unblocked again at 10:31:46 UTC, restored to its earlier on-state |
| Bluetooth | Pairing with headset, volume control | ✅ | A2DP stereo, volume both ways [user]; no UI slider on headset buttons |
| Bluetooth | Call audio through a headset | 🟡 | HFP AG now offered (UUID 111f) after enabling ofono bluez5 + hfp_ag_bluez5 (spec line committed, runtime-only on the phone until the next image); headset paired, call audio from the network reached the headset (user heard "number not reachable"), SCO link and volume sync in the journal. Open: microphone/uplink in a real answered call, answering/hanging up with the headset button |
| Bluetooth | Persistent MAC address | ✅† | BlueZ adapter dir and board-address are the wifi MAC minus 1 and were rewritten at this boot unchanged; no BT address was recorded before the reboot, so not a direct before/after |
| Camera | Proper cameras in use | ✅ | back and front camera both give photos and video [user 2026-12-25] |
| Camera | Flashlight (flash on photo) | ✅ | flash photo works [user] |
| Camera | Photo | ✅ | back and front camera, shutter sound audible [user 2026-12-25]; 3 JPEGs 1.3-3.0 MB written |
| Camera | Switch back/front camera | ✅ | works [user 2026-12-25] |
| Camera | Video | ✅ | back and front, 1080p and 2160p, with sound [user 2026-12-25]; files probed: H.264 Baseline ~12 Mbit/s, AAC-LC 48 kHz stereo 128 kbit/s; playback of back and front recordings smooth, sound good [user 2026-12-25]; hardware decoder sessions seen in dmesg |
| Cellular | Carrier info, signal strength | ✅ | operator name, roaming state, EDGE/LTE, strength [log] |
| Cellular | Change audio routing (speaker/earpiece) | ✅† | both routes in a call [user] |
| Cellular | Data connection | ✅† | EDGE, HTTP 200 [log]; needs jolla-settings-networking-multisim |
| Cellular | Enable/disable mobile data, flight mode | ✅ | data toggle works [user]; flight mode: connman OfflineMode True 10:31:20, ofono /ril_0 and /ril_1 Online=false, data context deactivated; Online=true again 10:31:46, data reg back to roaming at 10:31:47 UTC |
| Cellular | Incoming, outgoing calls | ✅ | outgoing [user]; incoming: ringing, call UI with answer/hang-up, clear voice, ringtone [user + log 2026-12-25]; incoming while in deep sleep not yet tested. With "4G calling" (IMS/VoLTE) on, the default on a fresh install, the closed vendor RIL (qcrild) used to abort on diverted calls and on calls that keep ringing ~5-7 s (same abort reported on the Sony Xperia 10 II). Fixed by a shim for qcrild (built in the device tree, packaged in droid-hal): voicemail called with 4G calling on and the greeting re-recorded, on the 5.1 image and again after the update to 5.2; logcat shows the shim catching the case, qcrild not restarted [user + log 2027-01-01] |
| Cellular | MMS in, out | ➖ | the test SIM's operator does not support MMS (no MMSC published); untested |
| Cellular | PIN unlock | ✅† | user: SIM PIN set in Settings, asked and accepted after the reboot (RAM boot), registered, PIN switched off again in Settings; log shows only "SIM card OK" and the known "Facility lock query error: INVALID_ARGUMENTS". † no ofono PinRequired trace, PIN never logged |
| Cellular | SMS in, out | ✅ | [user]; incoming SMS also wakes the phone from deep sleep |
| Cellular | Incoming SMS wakes the phone from suspend (extra) | ✅ | slept 99 % of 20 min (wifi/BT off); SMS at 11:53:34 UTC ended a sleep, ofonod "incoming sms" 30 ms later, wake source radio-interface [user + log]; wifi-on case still open |
| Cellular | Switch 2G/3G/4G for all SIMs | ✅† | tested with one SIM: gsm-only, prefer-3G (fell back to EDGE, no 3G network found) and lte-only switched live, LTE back in 3 s [log]. † 3G itself not seen; the default network mode of a clean image (`nr`) still to fix |
| Cellular | Switch preferred SIM (calls/SMS) | ⬜ | needs two SIMs; only one was available for testing. Data-SIM choice exists (multisim); voice/SMS selector untested |
| Cellular | Voice in calls | ✅† | both directions [user] |
| Endurance | Battery > 24 h from 100% | 🟡 | night idle (wifi on, data on): 94 -> 92 % in 6 h 9 min, 97.5 % asleep; a full 24 h with normal use is still not measured |
| Endurance | No reboot for 1 week | ⬜ | not measured |
| GPU | Boot into UI | ✅ | Sailfish UI instead of Lomiri [user] |
| GPU | Hardware video decoding | ✅ | playback of the 1080p and 4K H.264 recordings opened two Venus decoder sessions (msm_vidc type 1) of 11.6 s and 15.6 s, matching the video lengths |
| Misc | Anbox patches in kernel (UT) -> Waydroid | ✅† | container boots, touch (runner icon), sound, network, camera all work [user + log]: 2 photos and 2 x 10 s videos with front and rear camera. † optional by design, needs the staged RPMs + images, droid-config-beryllium-waydroid and a restart; not part of the image |
| Misc | AppArmor patches in kernel | ➖ | UBports-specific |
| Misc | Battery percentage | ✅ | capacity read [log] |
| Misc | Date/time correct after reboot | ✅† | flight mode, 17 min off: clock right to +10.3 s against an NTP-synced laptop, time zone kept, offline; the 10 s offset is unexplained |
| Misc | No error spam / service restarts | ❌ | triaged: 11379 journal lines in the first ~25 min of a boot, 4160 of them SELinux AVC (permissive, boot-time droid-hal-init/getprop/mount/udev), 1503 warnings+errors in 505 kinds; mostly upstream-common or driver chatter, no repeating service restart seen; nothing fixed yet |
| Misc | Offline charging | ✅ | phone off + cable -> `androidboot.mode=charger`, preinit "Booting to actdead.target", DSME Actdead, `jolla-actdead-charging` shows the battery with percentage and an animated plug (user); power key shows it again |
| Misc | Online charging | ✅ | status Charging, % rises [log] |
| Misc | Recovery image builds and works | ✅ | RAM boot, telnet shell |
| Misc | Reset to factory defaults | 🟡 | no in-device reset for now; reset = reflash following the install instructions, as for the Xperia 10 II/III. An in-device reset (fimage) is planned |
| Misc | SD card detection and access | ✅† | card detected (mmcblk0), auto-mounted by udisks under /run/media/defaultuser/<uuid>, ext4, top level listable [log]. † write and hot-plug not tested |
| Misc | Shutdown / reboot | ✅† | shutdown via the UI menu: clean systemd power-off (journal "Journal stopped" 07:17:00 UTC); cold start from fastboot boot fine; reboot via the UI not tested |
| Misc | Wireless charging | ➖ | no hardware |
| Network | NFC | ➖ | the Poco F1 has no NFC hardware; dmesg: "nq-nci 1-0028: nqx_probe: probing nqxx failed, check hardware" |
| Sensors | Automatic brightness | ✅ | [user 2026-12-24]; mce: als autobrightness enabled, levels 32/41 set [log] |
| Sensors | Fingerprint reader | ✅ | enrolled and used [user] |
| Sensors | GPS | ✅ | fix 6.5 min after the logger start outdoors (A-GPS use unknown), 21-23 satellites used, horizontal accuracy 3.2 m, vertical 3 m, position plausible [log]; reported altitude is probably ellipsoid height (unverified) |
| Sensors | Proximity during a call | ✅ | during the answered call mce logged proximity CLOSED -> display OFF and OPEN -> display ON within a second, three times (11:57:47-55 CET); user did not describe hand/ear position |
| Sensors | Rotation | ✅ | [user 2026-12-24]; no log line for it (sensorfw does not log orientation), sensor listed in 60-present-sensors.conf |
| Sensors | Touchscreen across whole surface | ✅ | fts_ts reported points in all 72 cells of a 6x12 grid, x 0..1079, y 0..2230 |
| Sound | Earphones detected, volume ok | 🟡 | Bluetooth ok; wired: LG in-ear earbuds play with good sound and working volume [user 2027-01-01], but are detected as headphones without microphone (kernel jack state LINEOUT: the microphone line reads open) and their button does nothing; whether the earbuds' own microphone works is still to be checked on another device |
| Sound | Loudspeaker, volume ok | ✅† | [user], after the /vendor firmware wait |
| Sound | Microphone, recording works | ✅† | heard in calls, voice recorder, video |
| Sound | System sounds and effects | ✅ | alarm, camera shutter, UI tap and volume sounds heard [user] |
| Sound | Alarm wakes the phone from suspend | ✅ | alarm 08:00 CET, phone in suspend with wifi on: timed fired at 08:00:01.79, alarm UI + display on 08:00:02.7, user confirms it rang |
| USB | ADB access (developer mode) | ✅† | ssh over RNDIS [log + user], needs unlock |
| USB | MTP access | ✅ | `usb_moded_util -s mtp_mode`: f_mtp active, mtp_service running, laptop enumerates MTP interface; user copied files phone->laptop and laptop->phone |
| USB | USB host (OTG) | ✅† | dock with stick + ethernet adapter enumerates and the stick reads. On bus power the link is full speed (~1 MB/s): HS chirp fails, vendor chirp-disable fallback; with externally powered dock all devices run 480 Mbit/s. PHY, DT, erratum fuse, PMIC booster ruled out; cause open, no further hardware tests possible (no other hub available). Keyboard/mouse untested |
| WiFi | Driver loaded at startup | ✅ | WPA2/WPA3, connects [log] |
| WiFi | Enable/disable and flight mode | ✅ | off/on [user]; flight mode: wifi Powered=False 10:31:18, back and connected by 10:31:56 UTC [log] |
| WiFi | Hotspot configure/serve clients | ✅ | on/off, one client associated and got an address, speedtest.net opened over the cellular uplink, wifi client reconnected after switch-off [user + log 2026-12-25]; changing name/password not confirmed separately |
| WiFi | Suspend with wifi connected (extra) | ✅ | with sailfish-connman-plugin-suspend (sets WoWLAN itself): 95.7 % asleep over 2 h 12 min, wifi stayed connected, 26/26 incoming TCP connects answered in ~240 ms; the plugin is part of the image [log 2027-01-01] |
| WiFi | Persistent MAC address | ✅ | wlan0 keeps the same MAC across reboots (read by the driver from wlan_mac.bin) [log] |
| Extra | Setup wizard completes | ✅ | [user] |
| Extra | Keystore (keymaster) stable | ✅† | after the patch-level fix |
| Extra | persist mounted rw as other ports | ✅ | through the standard droid-hal mount units, as the Sony and Fairphone 5 ports do [log] |
| Extra | Encryption of home | ✅ | a fresh install encrypts /home by default (LUKS, no question in the setup wizard) and asks for the code at boot [user + log 2027-01-01]; earlier test with the packages installed by hand: LUKS aes-xts-plain64, data kept |
| Extra | Boot splash | ✅ | Sailfish logo visible at a normal start from the internal boot (user, 2026-12-26); journal: `yamuisplash.service` "Started Simple yamui splash screen for SailfishOS" 4 s after the kernel start on both the internal and the earlier RAM boot |
| Extra | Boot image in the boot partition | ✅ | boots from the internal boot partition, kernel 4.9.337 (LineageOS 22.2 base), root on the LVM volume; hybris-boot.img from the packaged build, flashed from the image zip [log 2027-01-01] |
| Extra | OTA / CI / publish | ✅ | image built by CI, installed with the steps of INSTALL.md; update 5.1.0.11 -> 5.2.0.23 with `ssu re 5.2.0.23` and `version --dup` from the port's package repository, no errors; calls, sound, camera and torch work after it [user + log 2027-01-01]. An updated boot image reaches the boot partition: after an img-boot reinstall the next boot wrote /boot/hybris-boot.img to boot (checksum equal) and the phone started from it [log 2027-01-01] |

Not applicable to Sailfish OS
-----------------------------

Taken over from the UBports list, replaced or dropped: Lomiri UI / Spinner animation ("GPU: Boot
into Spinner animation and Lomiri UI" -> Sailfish UI), Anbox patches (-> Waydroid, see Misc),
AppArmor patches, "Rotation works in Lomiri" (-> rotation in the Sailfish UI), ADB access
(-> developer mode over ssh/RNDIS, see USB).

Original UBports list (reference, unchanged)
--------------------------------------------

* Actors: Manual brightness
* Actors: Notification LED
* Actors: Torchlight
* Actors: Vibration (works in QML apps, notifications, keyboard)
* Bluetooth: Driver loaded at startup
* Bluetooth: Enable/disable and flightmode works
* Bluetooth: Pairing with headset works, volume control ok
* Bluetooth: Persistent MAC address between reboots
* Camera: Ensure proper cameras are in use (On device with more than 2 logical cameras)
* Camera: Flashlight
* Camera: Photo
* Camera: Switch between back and front camera
* Camera: Video
* Cellular: Carrier info, signal strength
* Cellular: Change audio routings (Speakerphone, Earphone)
* Cellular: Data connection
* Cellular: Enable/disable mobile data and flightmode works
* Cellular: Incoming, outgoing calls
* Cellular: MMS in, out
* Cellular: PIN unlock
* Cellular: SMS in, out
* Cellular: Switch connection speed between 2G/3G/4G works for all SIMs
* Cellular: Switch preferred SIM for calling and SMS - only for devices that support it
* Cellular: Voice in calls
* Endurance: Battery lifetime > 24h from 100%
* Endurance: No reboot needed for 1 week
* GPU: Boot into SPinner animation and Lomiri UI
* GPU: Hardware video decoding
* Misc: Anbox patches applied to kernel
* Misc: AppArmor patches applied to kernel
* Misc: Battery percentage
* Misc: Date and time are correct after reboot (go to flight mode before)
* Misc: logcat, dmesg & syslog do not spam errors and service restarts
* Misc: Offline charging (Power down, connect USB cable, device should not boot to UT)
* Misc: Online charging (Green charging symbol, percentage increase in stats etc)
* Misc: Recovery image builds and works
* Misc: Reset to factory defaults
* Misc: SD card detection and access - only for devices that support it
* Misc: Shutdown / Reboot
* Misc: Wireless charging - only for devices that support it
* Network: NFC - only for devices that support it
* Sensors: Automatic brightness
* Sensors: Fingerprint reader, register and use fingerprints (Halium >=9.0 only)
* Sensors: GPS
* Sensors: Proximity works during a phone call
* Sensors: Rotation works in Lomiri
* Sensors: Touchscreen registers input across whole surface
* Sound: Earphones detected, volume control ok
* Sound: Loudspeaker, volume control ok
* Sound: Microphone, recording works
* Sound: System sounds and effects plays correctly (Camera shutter, Screenshot taken, Notifications)
* USB: ADB access
* USB: External monitor - only for devices that support it
* USB: MTP access
* WiFi: Driver loaded at startup
* WiFi: Enable/disable and flightmode works
* WiFi: Hotspot can be configured, switched on and off, can serve data to clients
* WiFi: Persistent MAC address between reboots

