#!/bin/bash
#
# gluon_wired: hop_penalty als Protokoll-Option anmelden, damit die
# Hop-Penalty fuer Kabel-Mesh (gluon.iface_*.batadv_hop_penalty) bei
# batman-adv ankommt. Ohne den Patch bleibt sie am Kabel immer 0.
# Einzelheiten im Patchkopf.
#
# Aendert eine Datei aus Gluons eigenem package/, die "make update" nicht
# anfasst; Phase post-update.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "gluon_wired: hop_penalty als Option anmelden"

# Gluon v2025.1.x traegt die Anmeldung seit d62b48df (11.12.2026, Backport
# von #3875) selbst, als erste Zeile. Unser Patch greift dann mit Versatz 1
# trotzdem und setzt die Zeile doppelt. Steht sie schon drin, ohne dass
# unser Patch rueckwaerts passt, kommt sie von upstream: dann abbrechen,
# damit Skript und Patch beim Gluon-Bump rausfliegen.
WIRED="package/gluon-core/files/lib/netifd/proto/gluon_wired.sh"
if grep -q 'proto_config_add_int hop_penalty' "$WIRED" \
   && ! patch -R -p1 -s -f --dry-run "${PATCH_STRICT[@]}" <"$PATCH_DIR/wired-hop-penalty.patch" >/dev/null 2>&1; then
  patch_abort "Gluon meldet hop_penalty in $WIRED schon selbst an (upstream d62b48df); bugfixes/wired-hop-penalty.* und den Eintrag in apply.sh entfernen."
fi

apply_patch "$PATCH_DIR/wired-hop-penalty.patch" \
  "package/gluon-core/files/lib/netifd/proto/gluon_wired.sh" \
  'proto_config_add_int hop_penalty'
