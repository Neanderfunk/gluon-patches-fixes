#!/bin/bash
#
# Stellt alle Pakete, die respondd brauchen, auf respondd-neander um (siehe
# add-gluon-respondd-neander.sh).
#
# Per Suche statt per Patch, damit auch ein Paket erfasst wird, das spaeter in
# Gluon oder einem Feed dazukommt. Bliebe eines uebrig, naehme der Bau dafuer
# still das alte respondd aus dem Paket-Feed von OpenWrt, das auch im Baum
# liegt. Deshalb zum Schluss die Pruefung, sie bricht den Bau ab.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "respondd: Abhaengigkeiten auf respondd-neander umstellen"

[ -f packages/gluon/net/respondd-neander/Makefile ] \
  || patch_abort "packages/gluon/net/respondd-neander fehlt (add-gluon-respondd-neander.sh in der Phase pre-update)."
[ ! -e packages/gluon/net/respondd ] \
  || patch_abort "packages/gluon/net/respondd gibt es noch."

# "+respondd" und "+BEDINGUNG:respondd" in DEPENDS, "respondd" als Wort in
# PKG_BUILD_DEPENDS. respondd-module-*, *-respondd und Texte bleiben.
LAUFZEIT='\+([^[:space:]:]+:)?respondd([[:space:]]|$)'
BAU='^[[:space:]]*PKG_BUILD_DEPENDS[[:space:]]*[:+?]?=(.*[[:space:]])?respondd([[:space:]]|$)'

# Der Feed "packages" ist der von OpenWrt, dort liegt das fremde respondd.
# Umbrochene Zeilen (Backslash am Ende) werden fuer die Suche verbunden. sed
# unten arbeitet zeilenweise; was es deshalb nicht erwischt, meldet die Pruefung
# am Ende.
finde_verweise ()
{
  local datei
  while IFS= read -r -d '' datei; do
    if sed -z 's/\\\n/ /g' "$datei" | grep -E -e "$LAUFZEIT" -e "$BAU" >/dev/null; then
      printf '%s\n' "$datei"
    fi
  done < <(find package packages -path packages/packages -prune -o -path '*/.git' -prune -o \
    -type f \( -name Makefile -o -name '*.mk' \) -exec grep -lZ respondd {} +)
}

ANZAHL=0
while read -r DATEI; do
  [ -n "$DATEI" ] || continue
  sed -E -i \
    -e 's/(\+([^[:space:]:]+:)?)respondd([[:space:]]|$)/\1respondd-neander\3/g' \
    -e '/^[[:space:]]*PKG_BUILD_DEPENDS[[:space:]]*[:+?]?=/s/([[:space:]=])respondd([[:space:]]|$)/\1respondd-neander\2/g' \
    "$DATEI"
  echo "  $DATEI: umgestellt."
  ANZAHL=$((ANZAHL + 1))
done < <(finde_verweise)

REST="$(finde_verweise)"
[ -z "$REST" ] || patch_abort "verlangt noch das alte respondd: $REST"

grep -qE '\+respondd-neander([[:space:]]|$)' package/gluon-respondd/Makefile \
  || patch_abort "package/gluon-respondd haengt nicht an respondd-neander."
[ "$ANZAHL" -gt 0 ] || echo "  nichts zu tun, schon umgestellt."
