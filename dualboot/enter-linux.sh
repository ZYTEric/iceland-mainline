#!/system/bin/sh
# Run as root in Android on an already provisioned OPD2513.
set -eu

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

verify() {
    printf '%s  %s\n' "$1" "$2" | sha256sum -c -
}

[ "$(id -u)" -eq 0 ] || fail 'Run this script as root in Android.'
[ "$#" -eq 4 ] || fail "Usage: $0 LOADER LOADER_SHA256 PAYLOAD_SHA256 ANDROID_BOOT_SHA256"
[ "$(getprop ro.product.model)" = OPD2513 ] || fail 'Expected OnePlus Pad 3 Pro (OPD2513).'
loader=$(realpath "$1") || fail 'Cannot resolve the loader path.'
loader_hash=$2
payload_hash=$3
android_hash=$4
for hash in "$loader_hash" "$payload_hash" "$android_hash"; do
    case "$hash" in *[!0-9a-f]*|'') fail 'Provide lowercase SHA-256 values.' ;; esac
    [ "${#hash}" -eq 64 ] || fail 'Provide complete SHA-256 values.'
done

slot=$(getprop ro.boot.slot_suffix)
case "$slot" in _a|_b) ;; *) fail "Unknown Android boot slot: $slot" ;; esac
boot=/dev/block/by-name/boot$slot
rootfs=/dev/block/by-name/rootfs
[ -b "$boot" ] && [ -b "$rootfs" ] || fail 'Expected boot and rootfs partitions are missing.'
[ -f "$loader" ] && [ "$(head -c 8 "$loader")" = 'ANDROID!' ] || fail 'Invalid loader image.'
verify "$loader_hash" "$loader" || fail 'Loader checksum mismatch.'
verify "$android_hash" "$boot" || fail 'Current Android boot checksum mismatch.'
loader_size=$(stat -c %s "$loader")
boot_size=$(blockdev --getsize64 "$boot")
[ "$loader_size" -gt 4096 ] && [ "$loader_size" -lt "$boot_size" ] &&
    [ "$((loader_size % 4096))" -eq 0 ] || fail 'Invalid loader size for this partition.'
blocks=$((loader_size / 4096))

mountpoint=$(mktemp -d /data/local/tmp/iceland-dualboot.XXXXXX)
mounted=0
stage=
slot_stage=
cleanup() {
    [ -z "$stage" ] || rm -f "$stage"
    [ -z "$slot_stage" ] || rm -f "$slot_stage"
    if [ "$mounted" -eq 1 ]; then umount "$mountpoint" || return 1; fi
    rmdir "$mountpoint"
}
trap cleanup EXIT

mount -t ext4 -o rw "$rootfs" "$mountpoint"
mounted=1
saved_boot=$mountpoint/boot/android-boot.img
saved_slot=$mountpoint/boot/android-slot
payload=$mountpoint/boot/linux-payload.img
[ -f "$payload" ] || fail 'Install the paired Linux payload in rootfs first.'
verify "$payload_hash" "$payload" || fail 'The installed payload checksum does not match.'

stage=$(mktemp "$mountpoint/boot/.android-boot.XXXXXX")
slot_stage=$(mktemp "$mountpoint/boot/.android-slot.XXXXXX")
dd if="$boot" of="$stage" bs=4M
verify "$android_hash" "$stage" || fail 'Android backup read-back failed.'
printf '%s\n' "$slot" > "$slot_stage"
mv -f "$stage" "$saved_boot"
stage=
mv -f "$slot_stage" "$saved_slot"
slot_stage=
sync

loader_matches() {
    checksum=$(dd if="$boot" bs=4096 count="$blocks" 2>/dev/null | sha256sum) || return 1
    [ "${checksum%% *}" = "$loader_hash" ]
}

if ! dd if="$loader" of="$boot" bs=4096 conv=fsync,notrunc || ! loader_matches; then
    printf '%s\n' 'Loader verification failed. Restoring the Android boot backup.' >&2
    dd if="$saved_boot" of="$boot" bs=4M conv=fsync || fail 'Rollback write failed. Recover from ABL Fastboot.'
    verify "$android_hash" "$boot" || fail 'Rollback verification failed. Recover from ABL Fastboot.'
    fail 'Android boot restored. Reboot cancelled.'
fi

umount "$mountpoint"
mounted=0
printf 'Verified Linux loader in boot%s. Rebooting into Ubuntu.\n' "$slot"
/system/bin/reboot
