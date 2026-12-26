#!/bin/bash
#
# wifi-scripts: Laenderkennung vor dem Start der Interfaces setzen und warten, wie
# OpenWrt es bis 24.10 tat. Sonst starten Radios mit der Sendeleistung der
# weltweiten Regdomain und behalten sie. Begruendung im Kopf des Patches.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "wifi-scripts: Laenderkennung vor dem Start der Interfaces setzen"

apply_patch "$PATCH_DIR/wifi-country-wait.patch" \
  "openwrt/package/network/config/wifi-scripts/files-ucode/lib/netifd/wireless/mac80211.sh" \
  'if (config.country_code &&'
