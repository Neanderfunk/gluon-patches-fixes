#!/bin/bash
#
# gluon-dnsmasq: das Merkmal fuer die dnsmasq-Variante ist in Gluon 2026.1
# vertauscht, Geraete mit dnsmasq-full laufen dadurch ohne DNS-Cache.
# Begruendung im Kopf des Patches. Entfaellt, sobald Gluon den Fix hat
# (freifunk-gluon/gluon#3905).
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "gluon-dnsmasq: Merkmal zur Variante passend"

apply_patch "$PATCH_DIR/dnsmasq-variant-marker.patch" \
  "package/gluon-dnsmasq/Makefile" \
  'PKG_CONFIG_DEPENDS := CONFIG_GLUON_DNSMASQ_VARIANT_TINY'
