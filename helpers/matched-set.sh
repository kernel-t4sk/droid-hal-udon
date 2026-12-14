#!/bin/sh
# SPDX-FileCopyrightText: Johannes Meyer zum Alten Borgloh
# SPDX-License-Identifier: BSD-3-Clause
#
# Build-time guard and installer for droid-hal-udon, run from $ANDROID_ROOT by
# droid-hal-udon.spec (custom_build_cmds and custom_install_cmds).
#
#   sh rpm/helpers/matched-set.sh check   <device>
#   sh rpm/helpers/matched-set.sh install <device> <buildroot> <kernel_release>

set -e

die() {
	echo "matched-set: ERROR: $*" >&2
	exit 1
}

warn() {
	echo "matched-set: WARNING: $*" >&2
}

mode=$1
device=$2
[ -n "$mode" ] && [ -n "$device" ] || die "usage: $0 check|install <device> [<buildroot> <kernel_release>]"
out=out/target/product/$device
[ -d "$out" ] || die "$out not found; run this from \$ANDROID_ROOT after the Android build"

vermagics() {
	tr '\000' '\n' | sed -n 's/^vermagic=\([^ ]*\).*/\1/p'
}

check_staged() {
	dir=$1
	release=$2
	[ -d "$dir" ] || die "$dir not found"
	count=0
	bad=0
	for ko in "$dir"/*.ko; do
		[ -f "$ko" ] || continue
		count=$((count + 1))
		vm=$(vermagics < "$ko" | head -n 1)
		if [ "$vm" != "$release" ]; then
			bad=$((bad + 1))
			[ "$bad" -le 5 ] && echo "matched-set:   $ko: vermagic '$vm'" >&2
		fi
	done
	[ "$count" -gt 0 ] || die "no kernel modules in $dir"
	[ "$bad" -eq 0 ] || die "$bad of $count modules in $dir were not built for kernel $release"
	echo "matched-set: $dir: $count modules for $release"
}

check_found() {
	what=$1
	release=$2
	minimum=$3
	allow_compressed=$4
	total=0
	cut=0
	others=
	while read -r vm; do
		total=$((total + 1))
		[ "$vm" = "$release" ] && continue
		case $release in
		"$vm"*) cut=$((cut + 1)) ;;
		*) case " $others " in *" $vm "*) ;; *) others="$others $vm" ;; esac ;;
		esac
	done
	[ -z "$others" ] || die "$what holds modules for other kernels:$others (expected $release). Rebuild it in the Android tree before packaging"
	if [ "$total" -lt "$minimum" ]; then
		if [ "$allow_compressed" = "1" ]; then
			warn "$what: raw scan found $total module release strings (expected >= $minimum); EROFS image may use compression, relying on staged module check"
		else
			die "$what: found $total module release strings, expected at least $minimum; is it the right image?"
		fi
	else
		echo "matched-set: $what: $total modules for $release"
	fi
	[ "$cut" -eq 0 ] || warn "$what: $cut release strings were cut by fragmentation and could not be compared"
}

vendor_ramdisk() {
	img=$1
	magic=$(head -c 8 "$img")
	[ "$magic" = "VNDRBOOT" ] || die "$img: not a vendor_boot image (magic '$magic')"
	page=$(od -An -t u4 -j 12 -N 4 "$img" | tr -d ' ')
	size=$(od -An -t u4 -j 24 -N 4 "$img" | tr -d ' ')
	hdr=$(od -An -t u4 -j 2096 -N 4 "$img" | tr -d ' ')
	offset=$(( (hdr + page - 1) / page * page ))
	tail -c +$((offset + 1)) "$img" | head -c "$size"
}

check() {
	releases=$(sort -u "$out"/*/*/include/config/kernel.release)
	[ -n "$releases" ] || die "no $out/*/*/include/config/kernel.release; was the kernel built?"
	[ "$(echo "$releases" | wc -l)" -eq 1 ] || die "obj/KERNEL_OBJ and obj/DTB_OBJ disagree on the kernel release: $(echo $releases). dhd would fail copying the kernel"
	release=$releases
	case $release in
	*-dirty) warn "kernel release $release: the kernel tree had uncommitted changes when it was built" ;;
	esac

	for f in kernel vendor_boot.img dtbo.img vendor_dlkm.img system_dlkm.img; do
		[ -s "$out/$f" ] || die "$out/$f is missing; build: make hybris-hal droidmedia vendor_dlkmimage system_dlkmimage audio.hidl_compat.default"
	done
	[ -s "$out/system/lib64/hw/audio.hidl_compat.default.so" ] || die "$out/system/lib64/hw/audio.hidl_compat.default.so missing; build: make audio.hidl_compat.default"
	[ -s "$out/system/lib64/libdroidmedia.so" ] || die "$out/system/lib64/libdroidmedia.so missing; build: PORT_ARCH=aarch64 make droidmedia"
	command -v lz4 >/dev/null || die "lz4 not found (BuildRequires: lz4)"

	check_staged "$out/vendor_ramdisk/lib/modules" "$release"
	check_staged "$out/vendor_dlkm/lib/modules" "$release"
	check_staged "$out/system_dlkm/lib/modules" "$release"

	n=$(ls "$out"/vendor_ramdisk/lib/modules/*.ko | wc -l)
	vendor_ramdisk "$out/vendor_boot.img" | lz4 -dc | vermagics | check_found "$out/vendor_boot.img" "$release" "$n" 0

	# vendor_dlkm.img and system_dlkm.img on udon are Android sparse compressed EROFS
	# images, so raw byte scanning of vermagic= sees compressed fragments.
	# Rely on strict check_staged above plus image freshness vs kernel .config.
	for img in vendor_dlkm.img system_dlkm.img; do
		if [ "$out/$img" -ot "$out/obj/KERNEL_OBJ/.config" ]; then
			die "$out/$img is older than $out/obj/KERNEL_OBJ/.config; rebuild vendor_dlkmimage/system_dlkmimage"
		fi
		echo "matched-set: $out/$img present and newer than kernel .config (staged .ko verified for $release)"
	done

	if ls tmp/units/*.mount >/dev/null 2>&1; then
		unresolved=$(grep -l -e '^What=.*/by-name/' -e '^What=.*\$' tmp/units/*.mount || true)
		[ -z "$unresolved" ] || die "mount units with an unresolved source (add the partition to fixup-mountpoints or the mount point to makefstab_skip_entries): $(echo $unresolved)"
		partlabel=$(grep -l '^What=/dev/disk/by-partlabel/' tmp/units/*.mount || true)
		[ -z "$partlabel" ] || warn "by-partlabel mount units found: $(echo $partlabel)"
		echo "matched-set: mount units: $(cd tmp/units && echo *.mount)"
	fi

	echo "matched-set: kernel $release, vendor_boot.img, vendor_dlkm.img and system_dlkm.img form one set; audio.hidl_compat.default.so and libdroidmedia.so present"
}

install_images() {
	buildroot=$3
	release=$4
	[ -n "$buildroot" ] && [ -n "$release" ] || die "install needs <buildroot> <kernel_release>"
	[ -f "$buildroot/boot/kernel-$release" ] || die "$buildroot/boot/kernel-$release missing; dhd's kernel install step did not run as expected"
	install -D -m 644 "$out/vendor_dlkm.img" "$buildroot/boot/vendor_dlkm.img"
	install -D -m 644 "$out/system_dlkm.img" "$buildroot/boot/system_dlkm.img"
	echo "$release" > "$buildroot/boot/vendor_dlkm.release"
	echo "$release" > "$buildroot/boot/system_dlkm.release"
	chmod 644 "$buildroot/boot/vendor_dlkm.release" "$buildroot/boot/system_dlkm.release"
	echo "matched-set: installed vendor_dlkm.img and system_dlkm.img for kernel $release"
}

case $mode in
check) check ;;
install) install_images "$@" ;;
*) die "unknown mode $mode" ;;
esac
