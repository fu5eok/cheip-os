#!/bin/sh
# Lumia 635 image from the shared MSM8x26 Lumia image.
# Usage: build.sh disk.img   (the qcom-msm8226 image, already through
# scripts/fix-extlinux.sh). Needs dtc 1.7.2, debugfs, sfdisk, python3;
# no root.
#
# Derived from the Lumia 636 (RM-1027) port and NOT yet tested on a Lumia
# 635. The kernel, the boot chain (BootShim + lk1st msm8226) and the system
# are the Lumia 735's. Only the device tree changes: dtb.py builds the 635
# tree from the moneypenny DTB in the boot partition and writes it under the
# name extlinux.conf, cheip-bootfix and cheip-helper use
# (qcom-msm8926-microsoft-superman-lte.dtb).
set -eu
IMG="$1"
HERE=$(dirname "$(readlink -f "$0")")
DTB=qcom-msm8926-microsoft-superman-lte.dtb
SRC=qcom-msm8226-microsoft-moneypenny.dtb
START=$(sfdisk -d "$IMG" | awk -F'[=,]' '/^.*1 :/ {gsub(/ /,"",$2); print $2; exit}')
SIZE=$(sfdisk -d "$IMG" | awk -F'[=,]' '/^.*1 :/ {gsub(/ /,"",$4); print $4; exit}')
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
dd if="$IMG" of="$TMP/boot" bs=512 skip="$START" count="$SIZE" status=none
debugfs -R "dump /$SRC $TMP/moneypenny.dtb" "$TMP/boot" >/dev/null 2>&1
[ -s "$TMP/moneypenny.dtb" ] || { echo "/$SRC not found in the boot partition" >&2; exit 1; }
python3 "$HERE/dtb.py" "$TMP/moneypenny.dtb" "$TMP/lumia635.dtb"
grep -q mppark "$TMP/lumia635.dtb"
debugfs -R "cat /extlinux/extlinux.conf" "$TMP/boot" 2>/dev/null | grep -q "fdt /$DTB"
debugfs -w -R "rm /$DTB" "$TMP/boot" >/dev/null 2>&1
debugfs -w -R "write $TMP/lumia635.dtb /$DTB" "$TMP/boot" >/dev/null 2>&1
debugfs -R "dump /$DTB $TMP/check.dtb" "$TMP/boot" >/dev/null 2>&1
cmp -s "$TMP/check.dtb" "$TMP/lumia635.dtb"
dd if="$TMP/boot" of="$IMG" bs=512 seek="$START" conv=notrunc status=none
echo "Lumia 635 device tree written to $IMG"
