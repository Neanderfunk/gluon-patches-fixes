#!/bin/bash
#
# batman-adv 2025.4: zwei Upstream-Fixes, die in OpenWrt routing openwrt-25.12
# (Stand bfe1c696, 0001-0112) noch fehlen. Keine CVE:
#   0900 742a0e35  tt: nur den nachgeschlagenen Eintrag aus dem Hash entfernen
#   0901 d0ded7c5  bla: backbone lasttime nur bei geaendertem Backbone
# Die beiden anderen aus dem Branch v2025.1.x (9c7a6f34, 745e4677) sind dort
# als 0097 und 0098 enthalten.
# Geprueft am 25.12.2026: Tarball 2025.4, alle Patches aus routing und Gluon,
# danach diese beiden, alles mit patch -F0. Gebaut 26.12.2026.
# Nummern ab 0900, damit sie hinter den Upstream-Patches angewendet werden.
# Faellt weg, sobald openwrt-25.12 die Fixes bringt (dann scheitert der
# Paketbau laut an doppelten Hunks).
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

SRC="$PATCH_DIR/packages/routing/batman-adv/patches"
DST="packages/routing/batman-adv/patches"

echo "batman-adv: zwei Upstream-Fixes nach openwrt-25.12 (0900, 0901)"

[ -d "$DST" ] || patch_abort "$DST gibt es nicht - passt der Pfad noch zum Baum?"
for f in "$SRC"/*.patch; do
  t="$DST/$(basename "$f")"
  if [ -f "$t" ] && cmp -s "$f" "$t"; then
    echo "  $t: liegt bereits im Baum."
  else
    [ -e "$t" ] && patch_abort "$t existiert mit anderem Inhalt - hat routing die Nummer belegt?"
    cp "$f" "$t" || patch_abort "$t liess sich nicht kopieren."
    echo "  $t: kopiert."
  fi
done
