#!/bin/bash
#
# Kernel: squashfs legt beim Mounten keinen Lesepuffer mehr an, den es nie
# benutzt.
#
# squashfs reserviert je Entpacker (CPU) einen Puffer in Blockgroesse
# ("read_page", bei Gluon 256 KiB). Mit SQUASHFS_FILE_DIRECT, der Vorgabe von
# OpenWrt, liest der Kernel direkt in den Page-Cache und fasst den Puffer nie
# an. Spart 256 KiB RAM auf Geraeten mit einer CPU, 1 MiB mit vier. Targets mit
# SQUASHFS_FILE_CACHE behalten den Puffer.
#
# Vier Upstream-Commits aus Linux 6.14, unveraendert, weder in 6.6.y noch in
# 6.12.y enthalten (Stand 26.12.2026):
#   490-01 78188dd1d24b  nicht mehr Fragment-Caches als Fragmente
#   490-02 49ff29240ebb  squashfs_cache_init() meldet Fehler als ERR_PTR
#                        (Voraussetzung fuer 490-03)
#   490-03 f5cc08737507  read_page nur noch mit SQUASHFS_FILE_CACHE
#   490-04 d7147a33570c  Korrektur zu 490-02
#
# Geprueft am 26.12.2026 mit Linux 6.12.122 (x86-64, QEMU, 72 MB RAM) und dem
# Rootfs des TL-WR1043ND v2: alle Dateien richtig gelesen, auch unter
# Speicherdruck. Am Geraet noch nicht getestet. Faellt weg mit einem Kernel
# ab 6.14.
#
# Legt die Patches nur ab: OpenWrt wendet target/linux/generic/backport-6.12/
# beim Kernel-Bau selbst an.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "Kernel: squashfs ohne ungenutzten Lesepuffer"

SRC="$PATCH_DIR/openwrt/target/linux/generic/backport-6.12"
DST=openwrt/target/linux/generic/backport-6.12

for datei in "$SRC"/490-0[1-4]-*.patch; do
  name="$(basename "$datei")"
  [ -f "$DST/$name" ] && ! cmp -s "$datei" "$DST/$name" \
    && patch_abort "$DST/$name existiert mit anderem Inhalt."
  copy_into_tree "$datei" "$DST/$name"
done
