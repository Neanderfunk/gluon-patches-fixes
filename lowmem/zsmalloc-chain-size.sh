#!/bin/bash
#
# Kernel: zsmalloc-Ketten von hoechstens 4 statt 8 Seiten, damit zram auf
# Geraeten mit 64 MB wirklich RAM frei macht. Einzelheiten im Patchkopf.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "Kernel: ZSMALLOC_CHAIN_SIZE 4 (weniger Verschnitt im zram)"

enter_dir openwrt

apply_patch "$PATCH_DIR/zsmalloc-chain-size.patch" \
  "target/linux/generic/config-6.12" \
  '^CONFIG_ZSMALLOC_CHAIN_SIZE=4$'
