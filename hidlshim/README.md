# libhidlshim_beryllium

Interposer for `android::hardware::hidl_string::setToExternal(const char*, size_t)`,
preloaded into the vendor qcrild by
`sparse/usr/libexec/droid-hybris/system/etc/init/qcrild_beryllium.rc`. It works
around a bug in the Qualcomm vendor RIL: `convertCallV13ToV12` copies
historyInfo with the destination's size, and libhidl then aborts qcrild on IMS
calls that are diverted, such as a call to voicemail with 4G calling on. Only
in that case does the shim use the real string length.

The built library is committed as
`sparse/usr/libexec/droid-hybris/system/lib64/libhidlshim_beryllium.so`, so the
package builds without this toolchain. `build.sh` rebuilds it with Android
clang r536225 (`CLANG=` to override) against generated bionic stub libraries;
no device files are needed. The result is bit-identical to the committed file:

    sha256 86b61ad47959f237d2d0e6f538be6496a9359a2da7a669e5c0e1497dcbd2dcb2
