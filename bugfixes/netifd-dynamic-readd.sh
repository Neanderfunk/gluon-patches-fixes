#!/bin/bash
#
# netifd: ein dynamisches Interface, das waehrend seines Abbaus neu angemeldet
# wird, nicht loeschen. Sonst fehlt das Mesh ueber Kabel nach dem Start auf
# x86-Knoten mit mehreren Mesh-Karten: Der Link der Bridge faellt beim
# Einhaengen kurz weg, Gluon meldet das Interface sofort neu an, und netifd
# loescht es trotzdem.
# Teil von netifd e2f28e5ec0a8 (02.07.2026), weder in openwrt-24.10 noch in
# openwrt-25.12 enthalten (Stand cbb83a18). Faellt weg, sobald netifd den
# Commit bringt (dann scheitert der Paketbau laut).
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "netifd: neu angemeldete dynamische Interfaces behalten"

NAME=900-interface-cancel-removal-on-redefine.patch
DIR=openwrt/package/network/config/netifd/patches
[ -f "$DIR/$NAME" ] && ! cmp -s "$PATCH_DIR/$DIR/$NAME" "$DIR/$NAME" \
  && patch_abort "$DIR/$NAME existiert mit anderem Inhalt."
copy_into_tree "$PATCH_DIR/$DIR/$NAME" "$DIR/$NAME"
