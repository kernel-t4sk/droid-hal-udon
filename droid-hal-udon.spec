# SPDX-FileCopyrightText: Johannes Meyer zum Alten Borgloh
# SPDX-License-Identifier: BSD-3-Clause
#
# droid-hal-udon: Sailfish OS droid-hal packages for the OnePlus Ace 2 / 11R
# (udon; PHK110 and CPH2487; SM8450 / taro), built from the hybris-23.2 (Android 16) tree.
# Checked out at $ANDROID_ROOT/rpm, with mer-hybris/droid-hal-device at rpm/dhd.
# After the Android build:
#   make hybris-hal droidmedia vendor_dlkmimage system_dlkmimage audio.hidl_compat.default
# build from $ANDROID_ROOT with:
#   rpm/dhd/helpers/build_packages.sh -d
#
# rpm expands macros in comments too, so no comment in this file may contain a
# percent sign. To disable a macro, delete its line; commenting it out is not
# enough.

%define device udon
%define vendor oneplus

%define vendor_pretty OnePlus
%define device_pretty Ace 2 / 11R

%define droid_target_aarch64 1

# hybris-boot.img and hybris-recovery.img come from droid-hal-img-boot-udon
# (mer-hybris/hybris-initrd, LVM root), which builds droid-hal-udon-img-boot
# and droid-hal-udon-img-recovery.
%define have_custom_img_boot 1
%define have_custom_img_recovery 1

# vendor_boot.img (cmdline, dtb, bootconfig, first-stage modules) and dtbo.img
# come from this Android build so their modules and dtb match the Sailfish kernel.
%define enable_vendor_boot_update 1
%define enable_dtbo_update 1

# Skip dynamic logical partitions in super (mounted by dmsetup-dynparts +
# systemd mount units), recovery/unused paths, and functionfs/cgroup mounts.
%define makefstab_skip_entries / /system_root /system /system_ext /product /vendor /vendor_dlkm /system_dlkm /odm /firmware /vendor/vm-system /dev/blkio /dev/usb-ffs/aoa /dev/usb-ffs/ctrl /dev/usb-ffs/ipcr /dev/ffs-diag /dev/ffs-diag-1 /dev/ffs-diag-2

# Root directory symlinks from the Android build owned by droid-hal-udon-detritus.
%define straggler_files \
/adb_keys\
/bugreports\
/cache\
/d\
/sdcard\
%{nil}

# Adreno GPU malloc hooks workaround in libhybris for Sailfish Browser on 64-bit Adreno.
%define android_config \
#define WANT_ADRENO_QUIRKS 1\
%{nil}

%define custom_build_requires BuildRequires: lz4

# Validate that kernel, vendor_boot.img, vendor_dlkm.img and system_dlkm.img
# share one kernel release and that audio.hidl_compat.default.so + libdroidmedia.so exist.
%define custom_build_cmds \
sh rpm/helpers/matched-set.sh check %{device}\
%{nil}

%define custom_install_cmds \
sh rpm/helpers/matched-set.sh install %{device} "$RPM_BUILD_ROOT" "$kernel_release"\
%{nil}

%include rpm/dhd/droid-hal-device.inc

%package vendor_dlkm
Summary: The vendor_dlkm img for droid-hal device: %{rpm_device}
Requires: droid-hal-%{rpm_device}-vendor_boot = %{version}-%{release}
Requires: oneshot
Requires(post): droid-config-flashing
%{_oneshot_requires_post}

%description vendor_dlkm
The vendor_dlkm.img (second-stage vendor kernel modules, EROFS) from the same
build as droid-hal-udon-kernel and droid-hal-udon-vendor_boot, together with
vendor_dlkm.release. Kernel, vendor_boot, vendor_dlkm and system_dlkm only work
as one matched set.

%post vendor_dlkm
if [ $1 -ne 1 ] ; then
  if [ -x /var/lib/platform-updates/flash-vendor_dlkm.sh ] ; then
    add-preinit-oneshot /var/lib/platform-updates/flash-vendor_dlkm.sh || :
  else
    echo "droid-hal-udon-vendor_dlkm: flash /boot/vendor_dlkm.img to vendor_dlkm_a from fastbootd before rebooting." >&2
  fi
fi

%files vendor_dlkm
%defattr(644,root,root,-)
/boot/vendor_dlkm.img
/boot/vendor_dlkm.release

%package system_dlkm
Summary: The system_dlkm img for droid-hal device: %{rpm_device}
Requires: droid-hal-%{rpm_device}-vendor_boot = %{version}-%{release}
Requires: oneshot
Requires(post): droid-config-flashing
%{_oneshot_requires_post}

%description system_dlkm
The system_dlkm.img (GKI system kernel modules, EROFS) from the same build as
droid-hal-udon-kernel and droid-hal-udon-vendor_boot, together with
system_dlkm.release. Kernel, vendor_boot, vendor_dlkm and system_dlkm only work
as one matched set.

%post system_dlkm
if [ $1 -ne 1 ] ; then
  if [ -x /var/lib/platform-updates/flash-system_dlkm.sh ] ; then
    add-preinit-oneshot /var/lib/platform-updates/flash-system_dlkm.sh || :
  else
    echo "droid-hal-udon-system_dlkm: flash /boot/system_dlkm.img to system_dlkm_a from fastbootd before rebooting." >&2
  fi
fi

%files system_dlkm
%defattr(644,root,root,-)
/boot/system_dlkm.img
/boot/system_dlkm.release
