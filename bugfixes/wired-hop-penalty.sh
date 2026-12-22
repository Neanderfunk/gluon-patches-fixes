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
# von #3875) selbst, als erste Zeile. Unser Patch griffe dann mit Versatz 1
# trotzdem und setzte die Zeile doppelt. Steht sie schon drin, ohne dass
# unser Patch rueckwaerts passt, kommt sie von upstream: nichts tun. Kein
# Abbruch, sonst liefen die Skripte dahinter (security/) nicht mehr.
# Skript, Patch und Eintrag in apply.sh entfallen mit dem Gluon-Bump.
WIRED="package/gluon-core/files/lib/netifd/proto/gluon_wired.sh"
if grep -q 'proto_config_add_int hop_penalty' "$WIRED" \
   && ! patch -R -p1 -s -f --dry-run "${PATCH_STRICT[@]}" <"$PATCH_DIR/wired-hop-penalty.patch" >/dev/null 2>&1; then
  echo "  HINWEIS: Gluon meldet hop_penalty schon selbst an (ab d62b48df), Patch entfaellt."
  exit 0
fi

apply_patch "$PATCH_DIR/wired-hop-penalty.patch" \
  "package/gluon-core/files/lib/netifd/proto/gluon_wired.sh" \
  'proto_config_add_int hop_penalty'
