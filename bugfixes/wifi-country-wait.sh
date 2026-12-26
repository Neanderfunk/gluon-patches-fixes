#!/bin/bash
#
# wifi-scripts: nach dem Setzen der Laenderkennung eine Sekunde warten, wie
# OpenWrt es bis 24.10 tat. Sonst starten Radios mit der Sendeleistung der
# weltweiten Regdomain und behalten sie. Begruendung im Kopf des Patches.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "wifi-scripts: nach dem Setzen der Laenderkennung warten"

apply_patch "$PATCH_DIR/wifi-country-wait.patch" \
  "openwrt/package/network/config/wifi-scripts/files-ucode/lib/netifd/wireless/mac80211.sh" \
  'sleep(1000);'
