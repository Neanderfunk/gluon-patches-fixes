#!/bin/bash
#
# image-customization.lua: feed_packages() - Pakete nur fuer den Paketfeed
# bauen, nicht ins Image. Einzelheiten im Patchkopf.
#
# Phase pre-update, aus demselben Grund wie disable-manifest.sh: Schon
# "make clean" wertet image-customization.lua aus. Muss nach
# disable-manifest.sh laufen (Kontext).
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "image-customization: feed_packages()"

apply_patch "$PATCH_DIR/feed-packages.patch" \
  "scripts/target_config_lib.lua" \
  'feed_packages'
