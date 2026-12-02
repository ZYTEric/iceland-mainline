#!/bin/sh
# Restore the Android boot image saved by the dual-boot switcher.
set -eu
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

fail() {
    printf '%s\n' "$*" >&2
    logger -t return-android -- "$*" || true
    exit 1
}

digest() {
    result=$(sha256sum "$1") || return 1
    printf '%s\n' "${result%% *}"
}

case "${1-}" in ''|--check) ;; *) fail "Usage: $0 [--check]" ;; esac
[ "$(id -u)" -eq 0 ] || fail 'Run return-android as root.'

image=/boot/android-boot.img
[ -f "$image" ] || fail "Missing Android backup: $image"
slot=$(cat /boot/android-slot) || fail 'Cannot read the saved Android slot.'
case "$slot" in
    a|_a) slot=a ;;
    b|_b) slot=b ;;
    *) fail "Invalid Android slot: $slot" ;;
esac
target=/dev/disk/by-partlabel/boot_$slot
[ -b "$target" ] || fail "Missing Android boot partition: $target"
image_size=$(stat -c %s "$image") || fail 'Cannot read Android backup size.'
target_size=$(blockdev --getsize64 "$target") || fail 'Cannot read boot partition size.'
[ "$image_size" -eq "$target_size" ] || fail 'Android backup and boot partition sizes differ.'
[ "$(head -c 8 "$image")" = 'ANDROID!' ] || fail 'Invalid Android boot image header.'
expected=$(digest "$image") || fail 'Cannot read the Android backup.'
actual=$(digest "$target") || fail 'Cannot read the boot partition.'
printf 'Slot: %s\nAndroid backup SHA-256: %s\nCurrent boot SHA-256: %s\n' "$slot" "$expected" "$actual"
[ "${1-}" != --check ] || exit 0

if [ "$actual" != "$expected" ]; then
    [ "$(blockdev --getro "$target")" = 0 ] || fail 'The boot partition is read-only.'
    dd if="$image" of="$target" bs=4M conv=fsync || fail 'Android boot write failed.'
    actual=$(digest "$target") || fail 'Android boot read-back failed.'
    [ "$actual" = "$expected" ] || fail 'Android boot read-back hash does not match.'
fi

logger -t return-android -- "Verified boot_$slot ($expected); requesting reboot into Android" || true
printf 'Verified boot_%s. Rebooting into Android.\n' "$slot"
exec /usr/bin/systemctl --no-block reboot
